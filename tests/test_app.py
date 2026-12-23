# -*- coding: utf-8 -*-
"""mcie-supervision : tests automatiques (python3 tests/test_app.py). Base temporaire, rien n'est modifié sur la machine."""
import http.client
import json
import os
import sys
import tempfile
import threading
import unittest
from pathlib import Path

TMP = tempfile.mkdtemp(prefix="mcie-test-")
os.environ["MCIE_DATA"], os.environ["MCIE_CONF"] = TMP + "/data", TMP + "/app.json"
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "mcie-supervision"))
from mcsocle import core, server  # noqa: E402
from mcsocle.chargement import charger  # noqa: E402

MDP = "Un-Bon-Secret-2026"


class Client:
    def __init__(self, login=None, mdp=MDP):
        self.cookie, self.jeton = "", ""
        if login:
            c, r = self("POST", "/api/connexion", dict(login=login, mdp=mdp))
            assert c == 200 and r.get("ok"), (c, r)
            self.moi = self("GET", "/api/moi")[1]
            self.jeton = self.moi["csrf"]

    def __call__(self, m, chemin, corps=None, entetes=None, brut=False):
        cx = http.client.HTTPConnection("127.0.0.1", PORT, timeout=20)
        h = {"Content-Type": "application/json", "Cookie": self.cookie, "X-MCIE-Jeton": self.jeton}
        h.update(entetes or {})
        cx.request(m, chemin, corps if isinstance(corps, (bytes, type(None))) else json.dumps(corps), h)
        r = cx.getresponse()
        d = r.read()
        if r.getheader("Set-Cookie"):
            self.cookie = r.getheader("Set-Cookie").split(";")[0]
        self.entetes = r.headers
        cx.close()
        return r.status, d if brut else json.loads(d or b"null")

    def ok(self, *a, **k):
        c, r = self(*a, **k)
        assert c == 200, (a[:2], c, r)
        return r


def setUpModule():
    global PORT, A, SRV
    charger()
    core.initialiser()
    core.inserer("utilisateur", dict(login="admin", nom="Admin", profil="admin", actif=1, source="local", mdp_hash=core.hacher(MDP), mail="admin@test.example"))
    SRV = server.Serveur(("127.0.0.1", 0), server.Gestion)
    PORT = SRV.server_address[1]
    threading.Thread(target=SRV.serve_forever, daemon=True).start()
    A = Client("admin")
    for l, p in COMPTES:
        A.ok("POST", "/api/o/utilisateur", dict(login=l, nom=l.title(), profil=p, mdp=MDP, mail=l + "@test.example", actif=1))
    globals().update({l: Client(l) for l, _ in COMPTES})
    ID.update({r["login"]: r["id"] for r in core.tous("SELECT id,login FROM utilisateur")})


def tearDownModule():
    SRV.shutdown()


ID = {}


class Commun(unittest.TestCase):
    def test_anonyme(self):
        for u in ("/api/moi", "/api/o/utilisateur", "/api/param", "/api/document/1", "/api/admin/journal", "/api/notifs"):
            self.assertEqual(Client()("GET", u)[0], 401)

    def test_csrf(self):
        x = Client("admin")
        x.jeton = "faux"
        self.assertEqual(x("POST", "/api/notifs", {})[0], 403)

    def test_blocage(self):
        A.ok("POST", "/api/o/utilisateur", dict(login="bloque", nom="B", profil=COMPTES[-1][1], mdp=MDP))
        self.assertEqual([Client()("POST", "/api/connexion", dict(login="bloque", mdp="non"))[0] for _ in range(9)], [401] * 8 + [429])
        server.ECHECS.clear()

    def test_reserve_admin(self):
        u = globals()[COMPTES[-1][0]]
        for a in ("/api/param", "/api/admin/etat", "/api/admin/journal", "/api/admin/jetons", "/api/sauvegarde/x"):
            self.assertEqual(u("GET", a)[0], 403, a)
        self.assertEqual(u("PUT", "/api/o/utilisateur/%d" % ID[COMPTES[-1][0]], dict(profil="admin"))[0], 403)
        self.assertEqual(u("PUT", "/api/param", dict(organisation="x"))[0], 403)

    def test_dernier_admin(self):
        self.assertEqual(A("PUT", "/api/o/utilisateur/%d" % ID["admin"], dict(actif=0))[0], 400)

    def test_secrets(self):
        A.ok("PUT", "/api/param", dict(smtp_mdp="motsecret", smtp_hote="mail.test"))
        self.assertNotIn("motsecret", json.dumps(A.ok("GET", "/api/param")))
        self.assertNotIn("pbkdf2", json.dumps(A.ok("GET", "/api/o/utilisateur/%d" % ID["admin"])))
        A.ok("PUT", "/api/param", dict(smtp_hote="autre.test"))
        self.assertEqual(core.param("smtp_mdp"), "")

    def test_traversee(self):
        for u in ("/../mcsocle/core.py", "/%2e%2e/mcsocle/core.py", "/x/../../etc/passwd"):
            self.assertEqual(A("GET", u, brut=True)[0], 404)

    def test_listes(self):
        for k in A.moi["objets"]:
            for s in ("?q=a+b&tri=nom", "/csv", "?tri=x;--&f_nom='"):
                self.assertEqual(A("GET", "/api/o/%s%s" % (k, s), brut=True)[0], 200, k + s)
            self.assertEqual(A("GET", "/api/choix/" + k)[0], 200, k)
        for u in ("/api/admin/etat", "/api/admin/journal", "/api/admin/courriels", "/api/admin/jetons", "/api/recherche?q=a", "/api/compteurs"):
            self.assertEqual(A("GET", u)[0], 200, u)

    def test_sauvegarde(self):
        g = A.ok("POST", "/api/o/groupe", dict(nom="Avant"))["id"]
        n = core.sauvegarder()
        core.executer("UPDATE groupe SET nom='Après' WHERE id=?", g)
        core.restaurer(core.SAUV / n)
        self.assertEqual(core.val("SELECT nom FROM groupe WHERE id=?", g), "Avant")


import socket
import struct
import subprocess
import time
import zlib

from appli import moteur, sondes

COMPTES = [("sup", "superviseur"), ("oper", "operateur"), ("lect", "lecteur")]


def serveur_tcp(f):
    s = socket.create_server(("127.0.0.1", 0))

    def b():
        while True:
            c, _ = s.accept()
            with c:
                f(c)
    threading.Thread(target=b, daemon=True).start()
    return s.getsockname()[1]


def faux_zabbix(c):
    r = c.recv(4096)
    cle = r[13:].decode()
    v = {"agent.ping": b"1", "system.cpu.util": b"12.5"}.get(cle, b"ZBX_NOTSUPPORTED\0Unsupported item key.")
    c.sendall(b"ZBXD\x01" + struct.pack("<II", len(v), 0) + v)


def faux_snmp():
    """Petit agent SNMP v2c (GET et GETNEXT) écrit pour les tests."""
    T, L, O = sondes._tlv, sondes._lire, sondes._oid
    don = {"1.3.6.1.2.1.1.3.0": T(0x43, (123456).to_bytes(3, "big")), "1.3.6.1.2.1.1.5.0": T(4, b"SW-TEST"), "1.3.6.1.2.1.2.2.1.8.1": sondes._entier(1), "1.3.6.1.2.1.2.2.1.8.2": sondes._entier(2),
           "1.3.6.1.2.1.31.1.1.1.1.1": T(4, b"Gi0/1"), "1.3.6.1.2.1.31.1.1.1.1.2": T(4, b"Gi0/2"), "1.3.6.1.2.1.31.1.1.1.6.1": T(0x46, (2 ** 40).to_bytes(6, "big"))}
    cles = sorted(don, key=lambda o: [int(x) for x in o.split(".")])
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.bind(("127.0.0.1", 0))

    def b():
        while True:
            d, a = s.recvfrom(4096)
            _, c, _ = L(d)
            _, _, i = L(c)
            _, com, i = L(c, i)
            t, p, _ = L(c, i)
            if com != b"public":
                continue
            _, rid, i = L(p)
            _, _, i = L(p, i)
            _, _, i = L(p, i)
            o = sondes._lire_oid(L(L(L(p, i)[1])[1])[1])
            if t == 0xA1:
                k = [int(x) for x in o.split(".")]
                o = next((x for x in cles if [int(y) for y in x.split(".")] > k), None)
            vb = T(0x30, T(6, O(o or "1.3.9")) + (don.get(o) or b"\x82\x00"))
            s.sendto(T(0x30, sondes._entier(1) + T(4, com) + T(0xA2, T(2, rid) + sondes._entier(0) + sondes._entier(0) + T(0x30, vb))), a)
    threading.Thread(target=b, daemon=True).start()
    return s.getsockname()[1]


def vider():
    while moteur.enregistrer(0.3):
        pass


class Sondes(unittest.TestCase):
    def test_zabbix(self):
        p = serveur_tcp(faux_zabbix)
        self.assertEqual(sondes.zabbix("127.0.0.1", p, "system.cpu.util", 2), "12.5")
        with self.assertRaisesRegex(sondes.Echec, "non prise en charge"):
            sondes.zabbix("127.0.0.1", p, "inconnu", 2)

    def test_snmp(self):
        p = faux_snmp()
        self.assertEqual(sondes.snmp("127.0.0.1", "public", "1.3.6.1.2.1.1.5.0", port=p)[1], "SW-TEST")
        self.assertEqual(sondes.snmp("127.0.0.1", "public", "1.3.6.1.2.1.31.1.1.1.6.1", port=p)[1], 2 ** 40)
        self.assertEqual(sondes.snmp_parcours("127.0.0.1", "public", "1.3.6.1.2.1.31.1.1.1.1", port=p), {"1": "Gi0/1", "2": "Gi0/2"})
        with self.assertRaisesRegex(sondes.Echec, "OID"):
            sondes.snmp("127.0.0.1", "public", "1.3.6.1.9.9", port=p)
        with self.assertRaisesRegex(sondes.Echec, "Pas de réponse"):
            sondes.snmp("127.0.0.1", "faux", "1.3.6.1.2.1.1.5.0", port=p, delai=.6)
        self.assertEqual(sondes._lire(sondes._entier(-129))[1], b"\xff\x7f")
        self.assertEqual(sondes._lire_oid(sondes._oid("1.3.6.1.4.1.99999.300.1")), "1.3.6.1.4.1.99999.300.1")
        h = sup.ok("POST", "/api/o/hote", dict(nom="SWITCH", adresse="127.0.0.1", snmp_port=p))["id"]
        l = sup.ok("POST", "/api/hotes/%d/interfaces" % h, {})
        self.assertEqual([(i["nom"], i["actif"]) for i in l], [("Gi0/1", True), ("Gi0/2", False)])
        sup.ok("POST", "/api/hotes/%d/interfaces" % h, dict(creer=["1"]))
        sup.ok("POST", "/api/hotes/%d/interfaces" % h, dict(creer=["1"]))
        self.assertEqual(core.val("SELECT count(*) FROM element WHERE hote_id=? AND decouverte='snmp:1'", h), 3)

    def test_http_tcp_dns_ping(self):
        h = dict(adresse="127.0.0.1", nom="x")
        e = lambda s, c, o="": sondes.mesurer(dict(sonde=s, cible=c, option=o), h, 3)
        self.assertEqual(e("http", "http://{ADRESSE}:%d/" % PORT, "code"), 200)
        self.assertEqual(e("http", "http://{ADRESSE}:%d/" % PORT, "contient:MCIE"), 1)
        self.assertEqual(e("http", "http://{ADRESSE}:%d/rien" % PORT, "code"), 404)
        self.assertEqual((e("tcp", str(PORT)), e("tcp", "1")), (1, 0))
        with self.assertRaises(sondes.Echec):
            e("http", "http://127.0.0.1:1/")
        with self.assertRaisesRegex(sondes.Echec, "introuvable"):
            sondes.mesurer(dict(sonde="ping", cible="etat", option=""), dict(adresse="hote.inexistant.invalid", nom="x"), 1)

    def test_certificat(self):
        import ssl
        d = tempfile.mkdtemp()
        subprocess.run(["openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes", "-days", "40", "-subj", "/CN=x", "-keyout", d + "/k", "-out", d + "/c"], check=True, capture_output=True)
        ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        ctx.load_cert_chain(d + "/c", d + "/k")

        def f(c):
            try:
                with ctx.wrap_socket(c, server_side=True) as t:
                    t.recv(1)
            except OSError:
                pass
        self.assertAlmostEqual(sondes.certificat("127.0.0.1:%d" % serveur_tcp(f), 3), 40, delta=.2)


class Moteur(unittest.TestCase):
    n = 0

    def hote(self, **k):
        Moteur.n += 1
        return sup.ok("POST", "/api/o/hote", dict(dict(nom="H%d" % Moteur.n), **k))["id"]

    def el(self, h, **k):
        return sup.ok("POST", "/api/o/element", dict(dict(nom="E", hote_id=h, sonde="trappe", cible="k", intervalle=60), **k))["id"]

    def dec(self, e, **k):
        return sup.ok("POST", "/api/o/declencheur", dict(dict(nom="{HOTE} : {VALEUR}", element_id=e, fonction="dernier", operateur=">", seuil="90", gravite="4"), **k))["id"]

    def recu(self, e, *v, pas=60, fin=None):
        t = (fin or time.time()) - pas * (len(v) - 1)
        with core.tx():
            for k, x in enumerate(v):
                moteur.recevoir(e, x, t + k * pas)

    def ouverts(self, h):
        return core.tous("SELECT * FROM probleme WHERE hote_id=? AND fin IS NULL", h)

    def test_seuil_et_retablissement(self):
        h = self.hote()
        e = self.el(h, unite="%")
        self.dec(e, retour="80")
        self.recu(e, 50, 95)
        p = self.ouverts(h)
        self.assertEqual((len(p), p[0]["nom"], p[0]["gravite"]), (1, "H%d : 95 %%" % Moteur.n, 4))
        self.recu(e, 85)
        self.assertEqual(len(self.ouverts(h)), 1)
        self.recu(e, 79)
        self.assertEqual(len(self.ouverts(h)), 0)

    def test_moyenne_demande_la_periode(self):
        h = self.hote()
        e = self.el(h)
        self.dec(e, fonction="min", periode=3, seuil="10")
        self.recu(e, 50)
        self.assertEqual(self.ouverts(h), [])
        self.recu(e, 50, 50, 50, 50, 50)
        self.assertEqual(len(self.ouverts(h)), 1)
        self.recu(e, 1)
        self.assertEqual(self.ouverts(h), [])

    def test_compteur(self):
        e = self.el(self.hote(), par_seconde=1, multiplicateur=8, unite="bit/s")
        self.recu(e, 1000, 7000, pas=60)
        self.assertEqual(core.val("SELECT valeur FROM element WHERE id=?", e), 800)
        self.recu(e, 5, fin=time.time() + 60)                 # compteur remis à zéro : pas de valeur négative
        self.assertEqual(core.val("SELECT valeur FROM element WHERE id=?", e), 800)

    def test_texte_et_erreur(self):
        h = self.hote()
        e = self.el(h, valeur_type="texte")
        self.dec(e, fonction="contient", seuil="ERREUR")
        self.recu(e, "tout va bien", "Erreur disque")
        self.assertEqual(len(self.ouverts(h)), 1)
        with core.tx():
            moteur.recevoir(e, None, time.time(), "Délai dépassé")
        self.assertEqual(core.val("SELECT erreur FROM element WHERE id=?", e), "Délai dépassé")

    def test_absence(self):
        h = self.hote()
        e = self.el(h)
        self.dec(e, fonction="absence", seuil="5")
        self.recu(e, 1)
        moteur.DEMARRE = 0
        moteur.absences()
        self.assertEqual(self.ouverts(h), [])
        core.modifier("element", e, dict(date=time.time() - 600))
        moteur.absences()
        self.assertEqual(len(self.ouverts(h)), 1)

    def test_maintenance_dependance_alertes(self):
        a = sup.ok("POST", "/api/o/alerte", dict(nom="A", gravite="3", canal="courriel", utilisateur_id=ID["oper"], retablissement=1))["id"]
        pere, fils, maint = self.hote(), None, self.hote()
        fils = self.hote(parent_id=pere)
        sup.ok("POST", "/api/o/maintenance", dict(nom="M", hote_id=maint, debut="2020-01-01", fin="2099-01-01"))
        es = [self.el(x) for x in (pere, fils, maint)]
        self.dec(es[0], gravite="5"), self.dec(es[1]), self.dec(es[2])
        for e in es:
            self.recu(e, 99)
        moteur.alerter()
        moteur.alerter()
        env = lambda h: core.val("SELECT count(*) FROM envoi e JOIN probleme p ON p.id=e.probleme_id WHERE p.hote_id=? AND e.alerte_id=?", h, a)
        self.assertEqual((env(pere), env(fils), env(maint)), (1, 0, 0))
        self.recu(es[0], 1)
        moteur.alerter()
        self.assertEqual((env(pere), env(fils)), (2, 1))          # rétablissement du père ; le fils, toujours en panne, est alors signalé
        self.assertTrue(any("Problème" in n["texte"] for n in oper.ok("GET", "/api/notifs")))
        sup.ok("DELETE", "/api/o/alerte/%d" % a)

    def test_itsm_et_webhook(self):
        recus = []

        def f(c):
            d = b""
            while b"\r\n\r\n" not in d:
                d += c.recv(65536)
            t, corps = d.split(b"\r\n\r\n", 1)
            n = int([l for l in t.split(b"\r\n") if l.lower().startswith(b"content-length")][0].split(b":")[1])
            while len(corps) < n:
                corps += c.recv(65536)
            recus.append((t.decode(), json.loads(corps)))
            c.sendall(b"HTTP/1.1 200 OK\r\nContent-Length: 9\r\nConnection: close\r\n\r\n{\"id\":42}")
        a = sup.ok("POST", "/api/o/alerte", dict(nom="ITSM", gravite="4", canal="itsm", url="http://127.0.0.1:%d" % serveur_tcp(f), jeton="mcie_x", retablissement=1))["id"]
        h = self.hote()
        e = self.el(h)
        self.dec(e)
        self.recu(e, 99)
        moteur.alerter()
        self.recu(e, 1)
        moteur.alerter()
        self.assertIn("POST /api/itil/ticket ", recus[0][0])
        self.assertIn("Bearer mcie_x", recus[0][0])
        self.assertTrue(any("/api/itil/ticket/42/evenement" in r[0] for r in recus))
        self.assertNotIn("mcie_x", json.dumps(oper("GET", "/api/o/alerte/%d" % a)[1]))
        sup.ok("PUT", "/api/o/alerte/%d" % a, dict(url="http://127.0.0.1:9", jeton="mcie_x"))
        self.assertIsNone(core.val("SELECT jeton FROM alerte WHERE id=?", a))
        sup.ok("DELETE", "/api/o/alerte/%d" % a)

    def test_modele(self):
        m = sup.ok("POST", "/api/o/modele", dict(nom="Mod"))["id"]
        e = sup.ok("POST", "/api/o/element", dict(nom="Web", modele_id=m, sonde="tcp", cible="80"))["id"]
        d = self.dec(e, seuil="1")
        h = self.hote()
        sup.ok("POST", "/api/hotes/%d/modele" % h, dict(modele_id=m))
        f = core.un("SELECT * FROM element WHERE hote_id=? AND origine_id=?", h, e)
        sup.ok("PUT", "/api/o/element/%d" % e, dict(cible="8080", modele_id=m))
        sup.ok("PUT", "/api/o/declencheur/%d" % d, dict(seuil="5"))
        self.assertEqual(core.val("SELECT cible FROM element WHERE id=?", f["id"]), "8080")
        self.assertEqual(core.val("SELECT seuil FROM declencheur WHERE element_id=?", f["id"]), "5")
        self.assertEqual(sup("PUT", "/api/o/element/%d" % f["id"], dict(cible="1"))[0], 400)
        sup.ok("DELETE", "/api/o/declencheur/%d" % d)
        self.assertEqual(core.val("SELECT count(*) FROM declencheur WHERE element_id=?", f["id"]), 0)
        sup.ok("DELETE", "/api/o/modele/%d" % m)
        self.assertEqual(core.val("SELECT count(*) FROM element WHERE hote_id=?", h), 0)

    def test_sonde_planifiee(self):
        from concurrent.futures import ThreadPoolExecutor
        h = self.hote(adresse="127.0.0.1")
        e = self.el(h, sonde="tcp", cible=str(PORT))
        core.executer("UPDATE element SET prochain=9e12 WHERE id<>?", e)
        with ThreadPoolExecutor(4) as ex:
            moteur.planifier(ex)
        vider()
        self.assertEqual(core.val("SELECT valeur FROM element WHERE id=?", e), 1)
        self.assertGreater(core.val("SELECT prochain FROM element WHERE id=?", e), time.time())
        self.assertIn("1", sup.ok("POST", "/api/hotes/%d/tester" % h, dict(element_id=e))["message"])

    def test_agent(self):
        h = self.hote()
        j = sup.ok("GET", "/api/o/hote/%d" % h)["_plus"]["jeton"]
        self.assertNotIn("jeton", lect.ok("GET", "/api/o/hote/%d" % h)["_plus"])
        self.assertNotIn(j, json.dumps(lect.ok("GET", "/api/o/hote/%d" % h)))
        d = dict(version="1", valeurs={"disque.utilise[/data]": [97, "%", "Disque /data"], "reseau.recu[eth0]": [1000, "bit/s", "eth0", 1]})
        self.assertEqual(Client()("POST", "/agent", d, {"Authorization": "Bearer faux"})[0], 401)
        self.assertEqual(Client().ok("POST", "/agent", d, {"Authorization": "Bearer " + j})["valeurs"], 2)
        self.assertIn("Disque /data presque plein", self.ouverts(h)[0]["nom"])
        c = tempfile.mkstemp()[1]
        Path(c).write_text("SERVEUR=http://127.0.0.1:%d\nJETON=%s\nEMPREINTE=\n" % (PORT, j))
        a = Path(core.WEB).parent / "agents" / "mcie-agent.py"
        r = subprocess.run([sys.executable, str(a)], capture_output=True, text=True, env=dict(os.environ, MCIE_AGENT_CONF=c))
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertGreater(core.val("SELECT count(*) FROM element WHERE hote_id=? AND sonde='agent'", h), 6)
        core.regler(dict(reseaux_agents="10.0.0.0/8"))
        self.assertEqual(Client()("POST", "/agent", d, {"Authorization": "Bearer " + j})[0], 403)
        core.executer("DELETE FROM param WHERE cle='reseaux_agents'")

    def test_zabbix_sender(self):
        h = self.hote()
        e = self.el(h, cible="sauvegarde.ok")
        s = socket.create_server(("127.0.0.1", 0))
        p = s.getsockname()[1]
        s.close()
        threading.Thread(target=moteur.ecouter_trappes, args=(p,), daemon=True).start()
        time.sleep(.3)
        d = json.dumps(dict(request="sender data", data=[dict(host="H%d" % Moteur.n, key="sauvegarde.ok", value="7"), dict(host="non", key="x", value="1")])).encode()
        with socket.create_connection(("127.0.0.1", p), 3) as c:
            c.sendall(b"ZBXD\x01" + struct.pack("<II", len(d), 0) + d)
            r = c.recv(4096)
        self.assertIn(b"processed: 1; failed: 1", r)
        self.assertEqual(core.val("SELECT valeur FROM element WHERE id=?", e), 7)

    def test_droits_et_pages(self):
        h = self.hote()
        e = self.el(h)
        self.dec(e)
        self.recu(e, 99)
        p = self.ouverts(h)[0]["id"]
        self.assertEqual(lect("POST", "/api/problemes/%d" % p, dict(prendre=1))[0], 403)
        self.assertEqual(oper("POST", "/api/o/hote", dict(nom="x"))[0], 403)
        self.assertEqual(oper("POST", "/api/decouverte", dict(plage="127.0.0.0/30"))[0], 403)
        self.assertEqual(sup("POST", "/api/decouverte", dict(plage="8.8.8.0/24"))[0], 400)
        oper.ok("POST", "/api/problemes/%d" % p, dict(prendre=1, texte="vu"))
        self.assertEqual(lect.ok("GET", "/api/problemes/%d" % p)["pris"], 1)
        oper.ok("POST", "/api/problemes/%d" % p, dict(fermer=1))
        moteur.tendances()
        c = sup.ok("POST", "/api/cartes", dict(nom="C", donnees=dict(noeuds=[dict(id="a", hote=h, x=1, y=2)], liens=[])))["id"]
        for u in ("/api/tableau", "/api/hotes", "/api/problemes?etat=tous", "/api/dernieres?q=e", "/api/series?ids=%d&heures=6" % e, "/api/series?ids=%d&heures=2000" % e, "/api/disponibilite", "/api/cartes/%d" % c, "/api/graphiques", "/agents/mcie-agent.ps1"):
            self.assertEqual(lect("GET", u, brut=True)[0], 200, u)
        self.assertEqual(Client()("GET", "/agents/../appli/api.py", brut=True)[0], 404)
        self.assertEqual(sup("POST", "/api/o/element", dict(nom="x", hote_id=h, sonde="http", cible="file:///etc/passwd"))[0], 400)


if __name__ == "__main__":
    unittest.main(verbosity=1)
