"""Tek parça arka planlı sahnelere engel düğümlerini yazar (yeniden çalıştırılabilir).

Her engel: StaticBody2D (y = taban) + Taban (CollisionPolygon2D) + On (OnEngel) / Siluet
(arka plandan kesilmiş Polygon2D). Koordinatlar arka plan görselinin pikselidir.
Godot kapalıyken ya da sahne kapalıyken çalıştır:  python araclar/engelleri_uret.py
"""
import re

KAT1 = {
    # ad: (y sırası, taban, siluet)
    "Sunak": (202, [(290,180),(318,190),(330,197),(330,208),(320,213),(306,217),(276,217),(262,211),(262,190)],
              [(283,161),(296,161),(303,170),(323,179),(322,187),(319,190),(327,193),(331,200),(328,209),(319,213),(310,212),(306,217),(290,214),(276,217),(262,211),(262,190),(259,181),(275,171)]),
    "ArkaSutun": (134, [(280,126),(299,126),(299,138),(280,138)],
                  [(282,95),(288,92),(295,95),(298,102),(298,130),(300,138),(280,138),(282,128)]),
    "SolSutun": (222, [(134,211),(149,211),(149,224),(134,224)],
                 [(135,144),(148,144),(148,172),(154,178),(154,186),(152,194),(148,192),(149,224),(135,224),(135,195),(131,192),(130,186),(135,180)]),
    "SagSutun": (222, [(436,211),(453,211),(453,224),(436,224)],
                 [(438,143),(453,143),(453,180),(458,190),(456,195),(453,190),(453,224),(436,224),(436,192),(432,190),(433,179),(438,178)]),
    "SolFener": (222, [(155,216),(167,216),(167,226),(155,226)],
                 [(157,203),(166,203),(168,215),(167,226),(155,226),(155,212)]),
    "SagFener": (220, [(419,214),(432,214),(432,223),(419,223)],
                 [(421,205),(428,205),(432,214),(432,223),(419,223),(419,213)]),
    "OnSutun": (296, [(278,290),(301,290),(301,302),(278,302)],
                [(281,258),(286,256),(293,257),(298,262),(298,290),(302,297),(302,302),(276,302),(276,296),(281,290)]),
    "SolDikili": (283, [(202,274),(218,274),(218,287),(202,287)],
                  [(203,267),(207,263),(214,264),(217,272),(219,282),(219,286),(203,286)]),
    "SagDikili": (296, [(347,284),(362,284),(362,300),(347,300)],
                  [(350,273),(354,268),(359,269),(361,276),(361,300),(345,300),(347,284)]),
    "SagKaya": (236, [(461,229),(478,229),(492,222),(506,222),(506,232),(480,264),(468,264),(450,260),(449,250),(459,246),(459,236)],
                [(463,222),(468,218),(475,218),(477,224),(477,236),(462,240),(461,232)]),
    "SolKaya": (252, [(80,218),(97,222),(112,230),(118,240),(120,247),(128,251),(127,263),(110,264),(96,242)], None),
    "SolMoloz": (284, [(164,280),(180,277),(198,279),(202,292),(164,294)], None),
    "SagMoloz": (284, [(383,278),(398,278),(411,284),(410,294),(380,292)], None),
}
AGAC = {
    "SolKaya": (314, [(130,306),(150,299),(198,299),(208,306),(206,316),(190,321),(165,318),(140,318)],
                [(150,288),(160,278),(172,276),(188,280),(197,288),(208,305),(206,314),(190,319),(170,318),(155,316),(150,300)]),
    "SagKaya": (318, [(424,314),(440,302),(490,301),(500,306),(500,318),(475,328),(452,326),(426,320)],
                [(418,300),(440,288),(458,281),(476,283),(486,290),(492,300),(500,305),(500,318),(476,327),(455,327),(425,320),(420,312)]),
    "OnKaya": (338, [(385,335),(396,331),(418,331),(430,340),(420,343),(385,342)], None),
    "KucukKayaSag": (296, [(380,292),(398,289),(410,291),(408,298),(380,298)], None),
    "KucukKayaSol": (312, [(222,311),(240,303),(257,304),(256,312),(238,317),(222,317)], None),
    "YolTasi": (336, [(211,333),(227,333),(227,339),(211,339)], None),
}
TABAN_KIMLIK = "Script\" path=\"res://scripts/efektler/on_engel.gd\" id=\"on_engel"


def dizi(p):
    return "PackedVector2Array(%s)" % ", ".join("%g" % round(v, 2) for q in p for v in q)


def dugumler(tablo, olcek, uv_olcek, doku, suzgec):
    s = '[node name="Engeller" type="Node2D" parent="Dunya"]\ny_sort_enabled = true\n\n'
    for ad, (y, taban, siluet) in tablo.items():
        x = sum(p[0] for p in taban) / len(taban)
        yer = (round(x * olcek), round(y * olcek))
        t = [(p[0] * olcek - yer[0], p[1] * olcek - yer[1]) for p in taban]
        s += f'[node name="{ad}" type="StaticBody2D" parent="Dunya/Engeller"]\nposition = Vector2({yer[0]}, {yer[1]})\n\n'
        s += f'[node name="Taban" type="CollisionPolygon2D" parent="Dunya/Engeller/{ad}"]\npolygon = {dizi(t)}\n\n'
        if siluet:
            g = [(p[0] * olcek - yer[0], p[1] * olcek - yer[1]) for p in siluet]
            u = [(p[0] * uv_olcek, p[1] * uv_olcek) for p in siluet]
            s += f'[node name="On" type="Node2D" parent="Dunya/Engeller/{ad}"]\nscript = ExtResource("on_engel")\n\n'
            s += f'[node name="Siluet" type="Polygon2D" parent="Dunya/Engeller/{ad}/On"]\n{suzgec}texture = ExtResource("{doku}")\npolygon = {dizi(g)}\nuv = {dizi(u)}\n\n'
    return s


def yaz(yol, eski_kok, *a):
    s = open(yol, encoding="utf-8", newline="").read()
    crlf = "\r\n" in s
    s = s.replace("\r\n", "\n")
    # Eski engel düğümleri (ilk sürüm: kökte daireler; sonrakiler: Dunya/Engeller)
    s = re.sub(r'\[node name="%s" type="StaticBody2D" parent="\."\]\n(?:.*\n)*?(?=\[node name="[^"]+" type="[^"]+" parent="\."\])' % eski_kok, "", s)
    s = re.sub(r'\[node name="Engeller" type="Node2D" parent="Dunya"\]\n(?:.*\n)*?(?=\[node name="[^"]+"[^\n]*parent="(?:\.|Dunya)")', "", s)
    s = re.sub(r'\[sub_resource type="CircleShape2D"[^\]]*\]\nradius = .*\n\n', "", s)
    if 'id="on_engel"' not in s:
        i = s.rindex("[ext_resource")
        i = s.index("\n", i) + 1
        s = s[:i] + '[ext_resource type="%s"]\n' % TABAN_KIMLIK + s[i:]
    bas = '[node name="Dunya" type="Node2D" parent="."]\ny_sort_enabled = true\n\n'
    assert s.count(bas) == 1, yol
    s = s.replace(bas, bas + dugumler(*a))
    open(yol, "w", encoding="utf-8", newline="").write(s.replace("\n", "\r\n") if crlf else s)
    print(yol, "yazıldı")


if __name__ == "__main__":
    yaz("scenes/kat_1.tscn", "Engeller", KAT1, 2.0, 1.0, "2_zemin", "")
    yaz("scenes/kutsal_agac_ikinci_kisim.tscn", "Kayalar", AGAC, 1.0, 1 / 0.47693, "2_agac", "texture_filter = 2\n")
