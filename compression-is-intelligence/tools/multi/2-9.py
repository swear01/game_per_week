import random
TERMS = """abacus,abstract,address,almanac,antenna,archive,ardour,arrow,atlas,audit,backlog,ballast,beacon,binder,bit,block,bobbin,bookmark,bridge,buffer,bulletin,cabinet,cable,cache,cadence,canvas,carbon,cartridge,catalogue,channel,chapter,checksum,cipher,circuit,clerk,clock,code,codebook,column,compass,counter,courier,cursor,dial,diary,dictionary,digit,dispatch,docket,drawer,dynamo,echo,edition,envelope,errata,exchange,fax,ferry,filament,filing,folio,footnote,frequency,fuse,gauge,gazette,glossary,graph,grid,harbour,header,hinge,index,ink,junction,keyboard,ledger,lever,lexicon,library,lighthouse,line,lookup,magnet,manifest,margin,memo,meter,microfilm,node,notation,octave,office,packet,page,parcel,pointer,postmark,pulse,quill,queue,receipt,register,relay,ribbon,roster,schedule,signal,spool,stamp,switchboard,tape,telegram,terminal,timetable,transcript,transmitter,tube,wire""".split(',')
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
