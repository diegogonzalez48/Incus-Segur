"""Genera els dibuixos del web.

    python3 eines/dibuixos/genera.py    ->  docs/assets/images/*.svg

Els SVG es desen al repositori: el web no carrega cap script ni cap CDN.
Per canviar un dibuix, edita aquest fitxer i torna'l a executar; no retoquis
els SVG a mà. L'estil (estil.py) és el mateix a tots els mòduls.
"""
from estil import *


def uid():
    d = Dibuix("sense-privilegis", 410, "Root a dins, ningú a fora",
        "En un contenidor sense privilegis, l'usuari 0 de dins és l'usuari 1000000 de l'amfitrió. Si algú s'escapa del contenidor, a fora no té cap permís. En un de privilegiat, el 0 de dins és el 0 de fora.")
    for y, t, c, b, n, f in ((62, "Sense privilegis (per defecte)", "t", "1000000", "no és ningú", d.be), (200, "Privilegiat", "v", "0", "és root de tot l'equip", d.creu)):
        col = C[c][0]; d.zona(28, y, 744, 122, t, c); d.bloc(160, y + 74, 190, 62, "root de dins", "UID 0", c=c); d.linia([(258, y + 74), (420, y + 74)], col, 3, fletxa=True); d.text(339, y + 64, "si s'escapa", 13, col, pes=600); d.bloc(530, y + 74, 212, 62, "UID " + b, "a l'amfitrió", c=c, ple=True); f(658, y + 70); d.text(700, y + 104, n, 13, col, pes=700) if c == "t" else d.text(688, y + 104, "root de tot", 13, col, pes=700)
    d.nota(338, "El nucli continua sent compartit: una fallada del nucli val per a tots dos.", "Quan no te'n refiïs, màquina virtual: Incus en fa amb la mateixa ordre i --vm.")
    return d


def zones():
    d = Dibuix("lab2-zones", 450, "El laboratori 2: tres ponts i un tallafocs",
        "L'atacant és a la xarxa WAN 10.0.0.0/24, el web a la DMZ 172.16.0.0/24 i pc01 a la LAN 192.168.10.0/24. fw01 és a les tres. De la WAN només s'arriba al web; de la DMZ no s'arriba a la LAN.")
    for x, y, w, h, n, ip, c in ((28, 66, 220, 130, "WAN", "10.0.0.0/24", "v"), (552, 66, 220, 130, "DMZ", "172.16.0.0/24", "o"), (290, 262, 220, 110, "LAN", "192.168.10.0/24", "t")): d.zona(x, y, w, h, n + " · " + ip, c)
    d.pc(138, 130, VERMELL); d.text(138, 174, "atacant  .66", 14, pes=700); d.servidor(662, 130, TARONJA); d.text(662, 174, "web01  .10", 14, pes=700); d.pc(400, 314, TEAL); d.text(400, 358, "pc01  .20", 14, pes=700); d.mur(400, 130); d.text(400, 88, "fw01", 16, VERMELL, pes=700); d.text(372, 112, ".2", 13, SUAU, "end"); d.text(424, 104, ".1", 13, SUAU, "start"); d.text(372, 186, ".1", 13, SUAU, "end")
    d.linia([(252, 122), (386, 122)], TINTA, 2.8); d.linia([(414, 122), (548, 122)], TEAL, 2.8, fletxa=True); d.text(484, 112, "80 i 443", 13, TEAL, pes=700);
    d.linia([(390, 258), (390, 162)], TEAL, 2.8); d.text(378, 214, "22, 80, 443", 13, TEAL, "end", 700)
    d.linia([(548, 150), (424, 150), (424, 224)], VERMELL, 2.6, "6 4"); d.creu(424, 236); d.text(446, 220, "DMZ → LAN: res", 13, VERMELL, "start", 700); d.linia([(252, 150), (352, 150)], VERMELL, 2.6, "6 4"); d.creu(366, 150); d.text(310, 172, "→ LAN: res", 13, VERMELL, pes=700)
    d.nota(388, "Els tres ponts no tenen sortida ni adreça a l'amfitrió: des d'aquí no s'arriba a l'aula.")
    return d


desa(uid, zones)
