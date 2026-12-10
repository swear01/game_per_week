# 判定引擎：計價（語法樹寫成 bits 的長度）、執行（計步、步數上限）、encoder。
# 瀏覽器裡由 Pyodide 執行，命令列用一般的 CPython，同一份。
import ast, math, collections, json

T = json.loads('{"stmt": {"Expr": 2, "Assign": 2, "AugAssign": 3, "For": 3, "While": 3, "If": 4, "Break": 7, "Continue": 7, "FunctionDef": 5, "Return": 6}, "expr": {"Call": 4, "Name": 2, "Int": 2, "Str": 4, "BinOp": 2, "UnaryOp": 7, "BoolOp": 7, "Compare": 5, "IfExp": 6, "Subscript": 5, "List": 6, "Tuple": 6}, "target": {"Name": 1, "Subscript": 2, "Tuple": 2}, "binop": {"Add": 2, "Sub": 3, "Mult": 2, "Mod": 3, "Pow": 6, "LShift": 6, "RShift": 6, "BitOr": 6, "BitXor": 5, "BitAnd": 5, "FloorDiv": 3}, "cmpop": {"Eq": 3, "NotEq": 4, "Lt": 2, "LtE": 3, "Gt": 3, "GtE": 4, "Is": 4, "IsNot": 4, "In": 4, "NotIn": 4}, "unop": {"USub": 2, "Not": 2, "Invert": 2, "UAdd": 2}, "boolop": {"And": 1, "Or": 1}}')
STMTS = (ast.Expr, ast.Assign, ast.AugAssign, ast.For, ast.While, ast.If, ast.Break, ast.Continue, ast.FunctionDef, ast.Return)
ALLOWED = STMTS + (ast.Module, ast.arguments, ast.arg, ast.Call, ast.Name, ast.Constant, ast.BinOp, ast.UnaryOp,
                   ast.BoolOp, ast.Compare, ast.IfExp, ast.Subscript, ast.List, ast.Tuple, ast.Load, ast.Store, ast.Attribute,
                   ast.unaryop, ast.boolop, ast.cmpop) + tuple(getattr(ast, k) for k in T['binop'])
BUILTINS = {'range': range, 'len': len, 'abs': abs, 'min': min, 'max': max, 'int': int}
STEP_LIMIT = 5_000_000


LANG = ['zh']   # judge() 依畫面語言設定
def tr(zh, en): return en if LANG[0] == 'en' else zh

class GameError(Exception):
    def __init__(self, msg, line=None):
        super().__init__(msg); self.line = line


def gamma(n): return 2 * n.bit_length() - 1
def lg(n): return math.ceil(math.log2(n)) if n > 1 else 0
def kind(n):
    if isinstance(n, ast.Constant): return 'Str' if isinstance(n.value, str) else 'Int'
    return type(n).__name__


def parse(src):
    try:
        tree = ast.parse(src)
    except SyntaxError as e:
        raise GameError(tr(f'語法錯誤：{e.msg}', f'Syntax error: {e.msg}'), e.lineno)
    calls = {id(n.func) for n in ast.walk(tree) if isinstance(n, ast.Call)}   # .append 只能拿來呼叫
    for n in ast.walk(tree):
        line = getattr(n, 'lineno', None)
        if not isinstance(n, ALLOWED):
            raise GameError(tr(f'不能用：{type(n).__name__}', f'Not allowed: {type(n).__name__}'), line)
        if isinstance(n, ast.Constant) and not (isinstance(n.value, str) or (type(n.value) is int and n.value >= 0)):
            raise GameError(tr('常數只能是非負整數或字串', 'Constants must be non-negative integers or strings'), line)
        if isinstance(n, ast.Name) and n.id.startswith('_') or isinstance(n, ast.FunctionDef) and n.name.startswith('_') or isinstance(n, ast.arg) and n.arg.startswith('_'):
            raise GameError(tr('名字不能以底線開頭', 'Names cannot start with an underscore'), line)
        if isinstance(n, ast.FunctionDef) and (n.decorator_list or n.args.defaults or n.args.vararg or n.args.kwarg or n.args.kwonlyargs):
            raise GameError(tr('函式只能有一般的參數', 'Functions take plain parameters only'), line)
        if isinstance(n, (ast.For, ast.While)) and n.orelse:
            raise GameError(tr('迴圈不能有 else', 'Loops cannot have else'), line)
        if isinstance(n, ast.Call) and (n.keywords or not isinstance(n.func, (ast.Name, ast.Attribute))):
            raise GameError(tr('呼叫只能是 名字(參數, ...)', 'Calls must look like name(args, ...)'), line)
        if isinstance(n, (ast.List, ast.Attribute)) and isinstance(n.ctx, ast.Store):   # [a, b] = …、x.append = … 不能當賦值的對象
            raise GameError(tr('賦值的左邊只能是名字、x[i] 或 a, b', 'You can only assign to a name, x[i], or a, b'), line)
        if isinstance(n, ast.Attribute) and (n.attr != 'append' or not isinstance(n.value, ast.Name) or id(n) not in calls):
            raise GameError(tr('點後面只能接 append：名字.append(值)', 'The only method is append: name.append(value)'), line)
    return tree


def price(src, w):
    """回傳 (總 bits, {行號: bits})。前序走訪，種類用看位置的 Huffman 碼，名字用自適應的表。"""
    tree = parse(src); per = collections.Counter(); seen = set()

    def name(ident, L):
        per[L] += lg(len(seen) + 1)
        if ident not in seen: per[L] += 3; seen.add(ident)

    def ex(n, group='expr'):
        per[n.lineno] += T[group][kind(n)]; visit(n)

    def stmts(body):
        per[body[0].lineno] += gamma(len(body) + 1)
        for s in body: per[s.lineno] += T['stmt'][kind(s)]; visit(s)

    def visit(n):
        L = n.lineno
        if isinstance(n, ast.Name): name(n.id, L)
        elif isinstance(n, ast.Constant):
            v = n.value
            per[L] += gamma(len(v) + 1) + w * len(v) if isinstance(v, str) else gamma(v + 1)
        elif isinstance(n, ast.BinOp): ex(n.left); per[L] += T['binop'][kind(n.op)]; ex(n.right)
        elif isinstance(n, ast.UnaryOp): per[L] += T['unop'][kind(n.op)]; ex(n.operand)
        elif isinstance(n, ast.BoolOp):
            per[L] += T['boolop'][kind(n.op)] + gamma(len(n.values) - 1); [ex(v) for v in n.values]
        elif isinstance(n, ast.Compare):
            per[L] += gamma(len(n.ops)); ex(n.left)
            for o, c in zip(n.ops, n.comparators): per[L] += T['cmpop'][kind(o)]; ex(c)
        elif isinstance(n, ast.IfExp): ex(n.test); ex(n.body); ex(n.orelse)
        elif isinstance(n, ast.Subscript): ex(n.value); ex(n.slice)
        elif isinstance(n, (ast.List, ast.Tuple)):
            per[L] += gamma(len(n.elts) + 1)
            for e in n.elts: ex(e, 'target' if isinstance(n.ctx, ast.Store) else 'expr')
        elif isinstance(n, ast.Call):
            if isinstance(n.func, ast.Attribute): name(n.func.value.id, L); name('.append', L)   # append 當成一個名字
            else: name(n.func.id, L)
            per[L] += gamma(len(n.args) + 1); [ex(a) for a in n.args]
        elif isinstance(n, ast.Expr): ex(n.value)
        elif isinstance(n, ast.Assign): per[L] += gamma(len(n.targets)); [ex(t, 'target') for t in n.targets]; ex(n.value)
        elif isinstance(n, ast.AugAssign): ex(n.target, 'target'); per[L] += T['binop'][kind(n.op)]; ex(n.value)
        elif isinstance(n, ast.For): ex(n.target, 'target'); ex(n.iter); stmts(n.body); per[L] += 1
        elif isinstance(n, (ast.While, ast.If)):
            ex(n.test); stmts(n.body); per[L] += gamma(len(n.orelse) + 1)
            for s in n.orelse: per[s.lineno] += T['stmt'][kind(s)]; visit(s)
        elif isinstance(n, ast.FunctionDef):
            name(n.name, L); per[L] += gamma(len(n.args.args) + 1)
            for a in n.args.args: name(a.arg, L)
            stmts(n.body)
        elif isinstance(n, ast.Return):
            per[L] += 1
            if n.value: ex(n.value)

    if tree.body: stmts(tree.body)
    return sum(per.values()), dict(per)


class _Instrument(ast.NodeTransformer):
    """每個敘述前插一個 _t()；每個運算改成 _op()，依運算元大小計步。"""
    def generic_visit(self, n):
        super().generic_visit(n)
        for f in ('body', 'orelse'):
            b = getattr(n, f, None)
            if isinstance(b, list) and b and isinstance(b[0], ast.stmt):
                setattr(n, f, self._body_after(b))
        return n

    def _body_after(self, body):
        out = []
        for s in body:
            out += [ast.copy_location(ast.Expr(ast.Call(ast.Name('_t', ast.Load()), [ast.Constant(s.lineno)], [])), s), s]
        return out

    def visit_BinOp(self, n):
        self.generic_visit(n)
        return ast.copy_location(ast.Call(ast.Name('_op', ast.Load()), [n.left, n.right, ast.Constant(type(n.op).__name__)], []), n)

    def visit_AugAssign(self, n):
        self.generic_visit(n)
        t, op = n.target, ast.Constant(type(n.op).__name__)
        if isinstance(t, ast.Subscript):   # x[f()] += 1：容器和索引只算一次
            return ast.copy_location(ast.Expr(ast.Call(ast.Name('_aug', ast.Load()), [t.value, t.slice, n.value, op], [])), n)
        return ast.copy_location(ast.Assign([t], ast.Call(ast.Name('_op', ast.Load()), [ast.Name(t.id, ast.Load()), n.value, op], [])), n)


import operator as O
BIG = 1 << 22   # 單一個值最多約 4M bits／4M 個元素，免得一行就把瀏覽器記憶體吃光
OPS = {'Add': O.add, 'Sub': O.sub, 'Mult': O.mul, 'FloorDiv': O.floordiv, 'Mod': O.mod, 'Pow': O.pow,
       'LShift': O.lshift, 'RShift': O.rshift, 'BitAnd': O.and_, 'BitOr': O.or_, 'BitXor': O.xor}


def _exec(src, env, limit, start=0, libs=False):
    tree = ast.fix_missing_locations(_Instrument().visit(parse(src)))
    steps = [start]; line = [None]   # start：多筆時接著前面幾筆的步數算

    def _t(L):
        steps[0] += 1; line[0] = L
        if steps[0] > limit: raise GameError(tr(f'超過步數上限 {limit:,}', f'Step limit {limit:,} exceeded'), L)

    def _op(a, b, o):
        if isinstance(a, int) and isinstance(b, int):
            if o == 'Pow' and (b > 4096 or a.bit_length() * b > BIG): raise GameError(tr('次方太大', 'Exponent too large'), line[0])
            if o == 'LShift' and b > 1 << 16: raise GameError(tr('左移太多', 'Shift too large'), line[0])
            steps[0] += max(a.bit_length(), b.bit_length()) // 64
        elif o == 'Mult' and isinstance(a, (int, str, list)) and isinstance(b, (int, str, list)):   # 'A' * n、[0] * n
            n = len(a) * b if isinstance(b, int) and not isinstance(a, int) else len(b) * a if isinstance(a, int) and not isinstance(b, int) else 0
            if n > BIG: raise GameError(tr('重複太多次', 'Repeated too many times'), line[0])
            steps[0] += max(n, 0) // 64
        steps[0] += 1
        return OPS[o](a, b)

    def _aug(c, i, v, o):
        c[i] = _op(c[i], v, o)

    def _tl(L):
        steps[0] += 1
        if steps[0] > limit: raise GameError(tr(f'超過步數上限 {limit:,}', f'Step limit {limit:,} exceeded'), line[0])

    g = {'__builtins__': {}, **BUILTINS, **env, '_t': _t, '_tl': _tl, '_op': _op, '_aug': _aug}
    try:
        if libs: exec(_LIBCODE, g)   # 先放進函式庫；玩家自己 def 的同名函式會蓋掉它
        exec(compile(tree, '<program>', 'exec'), g)
    except GameError as e:
        if e.line is None: e.line = line[0]
        raise
    except Exception as e:
        raise GameError(f'{type(e).__name__}: {e}', line[0])
    return g, steps[0]


def _symbols(v, sym):
    """decoder 留下的 data → 符號編號的 list。data 可以是字串，或 list（元素是編號或字串）。"""
    if isinstance(v, str): v = [v]
    if not isinstance(v, list): raise GameError(tr('decoder 結束時 data 要是字串或 list', 'When the decoder ends, data must be a string or a list'))
    out = []
    for x in v:
        if isinstance(x, str):
            for c in x:
                if c not in sym: raise GameError(tr(f'符號表裡沒有 {c!r}', f'{c!r} is not in the symbol table'))
                out.append(sym.index(c))
        elif type(x) is int and 0 <= x < len(sym): out.append(x)
        else: raise GameError(tr(f'data 裡只能放 0–{len(sym) - 1} 的整數或字串，有一個是 {x!r}', f'data may hold only integers 0–{len(sym) - 1} or strings, found {x!r}'))
    return out


# pack：壓縮後的資料，兩種形式。
# 非負整數的 list：每個數字都用「最大那個數要幾個 bit」來存，0/1 的 list 就是每個 1 bit。
# 字串：照存成檔案的大小算，UTF-8 每 byte 8 bits。手寫的 pack 一律是字串；整數的 list 只能由 encoder 產生。
def pack_size(v):
    if isinstance(v, str): return 8 * len(v.encode())
    return len(v) * max(1, max(v, default=0).bit_length())
def pack_value(v):
    if isinstance(v, str): return v
    if isinstance(v, list) and all(type(x) is int and x >= 0 for x in v): return list(v)
    raise GameError(tr('pack 要是字串，或非負整數的 list', 'pack must be a string or a list of non-negative integers'))
def packs_size(parts):   # 多筆：每筆讀的是「共用 + 這一筆」接起來的 list，寬度照全部裡最大的數算
    if all(isinstance(x, list) for x in parts):
        return sum(map(len, parts)) * max(1, max((max(x, default=0) for x in parts), default=0).bit_length())
    return sum(map(pack_size, parts))
def join_pack(a, b):
    if not a: return b
    if not b: return a
    if type(a) is not type(b): raise GameError(tr('共用的 pack 和這一筆的 pack 要是同一種（都是 list 或都是字串）', 'The shared pack and this case\'s pack must be the same kind (both lists or both strings)'))
    return a + b


# 函式庫：一開始全部開放。每一支都是一份遊戲語言寫的標準實作，執行時照常計步（和自己寫一份一樣）。
# 價錢 = 這份實作在遊戲裡的大小，decoder 用到才收、同一支只收一次；gamma、rice、huffman 用 read 寫成，用到時 read 也收。
# 自己 def 了同名函式就用自己的、不收錢。
LIBSRC = {
'read': """p = [0]
def read(n):
    v = 0
    for i in range(n):
        v += v + pack[p[0]]
        p[0] += 1
    return v
""",
'gamma': """def gamma():
    z = 0
    while not read(1):
        z += 1
    return (1 << z) + read(z)
""",
'rice': """def rice(k):
    q = 0
    while read(1):
        q += 1 << k
    return q + read(k)
""",
'huffman': """def huffman(c, s):
    v = 0
    k = 0
    for L in range(1, 66):
        v += v + read(1)   # 和 gamma、rice 一樣走 read，自己 def 的 read 也接得上
        if v < c[L]:
            return s[k + v]
        v -= c[L]
        k += c[L]
""",
'copy': """def copy(data, back, n):
    for i in range(n):
        data.append(data[-back])
""",
}
LIBDEPS = {'gamma': ('read',), 'rice': ('read',), 'huffman': ('read',)}
_base = price(LIBSRC['read'], 1)[0]
LIBCOST = {k: _base if k == 'read' else price(LIBSRC['read'] + v, 1)[0] - _base if k in LIBDEPS else price(v, 1)[0] for k, v in LIBSRC.items()}


class _LibLines(ast.NodeTransformer):   # 函式庫裡的計步不改「目前在第幾行」，出錯時指向呼叫它的那一行
    def visit_Name(self, n):
        if n.id == '_t': n.id = '_tl'
        return n
_LIBCODE = compile(ast.fix_missing_locations(_LibLines().visit(_Instrument().visit(
    ast.parse(''.join(LIBSRC.values()).replace('p = [0]', '_p = [0]').replace('p[0]', '_p[0]'))))), '<library>', 'exec')


def lib_charge(src):
    tree = parse(src)
    mine = {n.name for n in ast.walk(tree) if isinstance(n, ast.FunctionDef)}
    used = {n.id for n in ast.walk(tree) if isinstance(n, ast.Name) and isinstance(n.ctx, ast.Load) and n.id in LIBCOST} - mine   # f = read 也算
    used |= {d for u in used for d in LIBDEPS.get(u, ()) if d not in mine}
    return {k: LIBCOST[k] for k in sorted(used)}


def run_program(src, pack, sym, limit=STEP_LIMIT, start=0):
    """decoder 拿到 pack，結束時留下 data。"""
    pack = list(pack) if isinstance(pack, list) else pack
    g, steps = _exec(src, {'pack': pack}, limit, start, libs=True)
    if 'data' not in g: raise GameError(tr('decoder 結束時要有 data', 'The decoder must leave a variable named data'))
    return _symbols(g['data'], sym), steps


def run_encoder(src, data, program, multi):
    """encoder 拿到 data（符號編號；多筆時是每一筆的 list），結束時留下 pack。
    多筆時 pack 是 len(data)+1 份：第一份共用，接著每筆一份（也可以只給每筆一份）。"""
    g, _ = _exec(src, {'data': [list(d) for d in data] if multi else list(data), 'str': str, 'program': program}, STEP_LIMIT * 4)
    prog = g.get('program')
    if not isinstance(prog, str): raise GameError(tr('encoder 結束時 program 要是字串', 'program must be a string when the encoder ends'))
    if 'pack' not in g: raise GameError(tr('encoder 結束時要有 pack', 'The encoder must leave a variable named pack'))
    b = g['pack']
    if not multi: return prog, pack_value(b), None
    if not isinstance(b, list) or len(b) not in (len(data), len(data) + 1) or not all(isinstance(x, (list, str)) for x in b):
        raise GameError(tr(f'多筆時 pack 要是 {len(data) + 1} 份：第一份共用，接著每筆一份',
                           f'With several cases, pack must be {len(data) + 1} parts: shared first, then one per case'))
    if len(b) == len(data): b = [[]] + b
    return prog, pack_value(b[0]), [pack_value(x) for x in b[1:]]


def _diff(out, data):
    i = next((k for k, (a, b) in enumerate(zip(out, data)) if a != b), min(len(out), len(data)))
    msg = (tr(f'第 {i + 1} 個字開始不同', f'Differs from character {i + 1}') if i < min(len(out), len(data))
           else tr(f'輸出 {len(out)} 個字，data 有 {len(data)} 個', f'Printed {len(out)} characters, data has {len(data)}'))
    return i, msg


def measure(program_src, pack_src, multi, nsym):
    """編輯中即時算大小，不執行：decoder 的 bits（含每一行）和手寫 pack 的 bits。decoder 寫到一半算不出來時 program 是 None。"""
    r = {'pack': sum(pack_size(x) for x in (pack_src.rstrip('\n').split('\n') if multi else [pack_src]))}
    try:
        r['program'], r['per'] = price(program_src, max(1, lg(nsym)))
        r['libs'] = lib_charge(program_src); r['program'] += sum(r['libs'].values())
    except Exception: r['program'] = None
    return json.dumps(r)


def judge(level_json, encoder_src, program_src, pack_src='', lang='zh'):
    """畫面呼叫的唯一入口。回傳 JSON 字串。
    多筆（level 有 cases）：program 只算一次；每一筆各跑一次，讀「共用的 pack」接上「這一筆的 pack」。
    手寫的 pack 在多筆時一行一份：第一行共用，接著每筆一行。"""
    LANG[0] = lang
    L = json.loads(level_json); sym = L['sym']; multi = 'cases' in L
    limit = L.get('limit', STEP_LIMIT)   # 所有筆 decode 的合計上限；encoder 不計
    cases = [[sym.index(c) for c in d] for d in (L['cases'] if multi else [L['data']])]
    w = max(1, lg(len(sym))); r = {'ok': False}
    try:
        stage = 'encoder'
        if encoder_src.strip():
            prog, shared, per = run_encoder(encoder_src, cases if multi else cases[0], program_src, multi)
            if prog != program_src: r['generated'] = program_src = prog
        else:
            stage = 'pack'
            lines = pack_src.rstrip('\n').split('\n') if multi else [pack_src]
            if multi and len(lines) - 1 > len(cases): raise GameError(tr(f'只有 {len(cases)} 筆', f'There are only {len(cases)} cases'))
            shared, per = lines[0], ((lines[1:] + [''] * len(cases))[:len(cases)] if multi else None)
        stage = 'program'
        total, perline = price(program_src, w); r['libs'] = lib_charge(program_src); total += sum(r['libs'].values())
        packs = [join_pack(shared, b) for b in per] if multi else [shared]
        r.update(program=total, pack=packs_size([shared] + (per or [])), per=perline, outputs=[], steps=0)
        for k, (pack, data) in enumerate(zip(packs, cases)):
            try:
                out, steps = run_program(program_src, pack, sym, limit, r['steps'])
            except GameError as e:
                r['case'] = k; raise
            r.setdefault('caseSteps', []).append(steps - r['steps']); r['steps'] = steps   # steps 已含前面幾筆
            r['outputs'].append(''.join(sym[i] for i in out))
            if out != data:
                r['diff'], r['error'] = _diff(out, data); r['case'] = k; break
        else: r['ok'] = True
    except GameError as e:
        r.update(error=e.args[0], line=e.line, stage=stage)
    except RecursionError:   # 運算式或遞迴太深
        r.update(error=tr('程式疊得太深了（運算式太長或遞迴太多層）', 'Too deeply nested (a very long expression or deep recursion)'), stage=stage)
    if multi and 'case' in r and 'error' in r: r['error'] = tr(f'第 {r["case"] + 1} 筆：', f'Case {r["case"] + 1}: ') + r['error']
    return json.dumps(r, ensure_ascii=False)
