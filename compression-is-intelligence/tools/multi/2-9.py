import random
# 小行星的照片索引：每顆小行星（IAU 正式名稱）後面是拍到它的照片編號，由小到大
TERMS = """aegina,aegle,aglaja,alexandra,alkmene,amphitrite,angelina,antiope,arethusa,ariadne,artemis,asia,astraea,atalante,aurora,ausonia,beatrix,bellona,bennu,camilla,ceres,circe,concordia,cybele,danae,daphne,diana,didymos,dike,dione,doris,echo,egeria,elpis,erato,eros,eugenia,eunike,eunomia,euphrosyne,europa,eurydike,eurynome,euterpe,feronia,fides,flora,fortuna,freia,frigga,galatea,gaspra,harmonia,hebe,hekate,hektor,helena,hera,hertha,hesperia,hestia,hygiea,ianthe,ida,io,irene,iris,isis,itokawa,julia,juno,kalliope,kalypso,klio,klotho,klymene,klytia,laetitia,leda,leto,leukothea,lutetia,maja,massalia,mathilde,melete,melpomene,metis,minerva,miriam,mnemosyne,nemausa,niobe,nysa,pales,pallas,pandora,panopaea,parthenope,phocaea,polyhymnia,pomona,proserpina,psyche,ryugu,sappho,semele,steins,sylvia,terpsichore,thalia,themis,thetis,thisbe,undina,urania,vesta,victoria,virginia""".split(',')
SYM = ['\n', ' ', ','] + list('0123456789') + [chr(c) for c in range(65, 91)] + [chr(c) for c in range(97, 123)]
def cases():
    r = random.Random(91); ts = TERMS[:]; r.shuffle(ts)
    out = []
    for n, cap in ((30, 480), (30, 300), (30, 420), (29, 360)):
        grp, ts = sorted(ts[:n]), ts[n:]
        lines = []
        for t in grp:
            k = r.choice([2, 2, 3, 3, 4, 5, 6, 8]); p = r.randint(1, 60); pg = [p]
            while len(pg) < k:
                p += 1 + min(int(r.expovariate(1 / 30)), 200)
                if p > cap: break
                pg.append(p)
            lines.append(t.capitalize() + ' ' + ', '.join(map(str, pg)))
        out.append('\n'.join(lines))
    return out
