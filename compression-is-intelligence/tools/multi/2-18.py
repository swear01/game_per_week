# 2-18 大字典的詞目：三冊詞典，各取 700 個詞目（每隔 40 個取一個）
SYM = ['\n'] + [chr(97 + i) for i in range(26)]
def cases():
    ws = [x for x in open(__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.dirname(__import__('os').path.abspath(__file__))), 'words.txt')).read().split('\n') if x.isalpha() and x.islower()]
    ws = ws[::40]
    n = len(ws) // 3
    return ['\n'.join(ws[k * n:k * n + 700]) + '\n' for k in range(3)]
