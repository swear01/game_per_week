# 2-18 用過的字：船員和地球上的朋友玩拼字遊戲，規則是用過的字不能再用，所以兩邊要有同一份「用過的字」。三季，每季 700 個，照字母排好。
# 字取自 words.txt（Webster 1934，版權已過期），每隔 40 個取一個。
SYM = ['\n'] + [chr(97 + i) for i in range(26)]
def cases():
    ws = [x for x in open(__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.dirname(__import__('os').path.abspath(__file__))), 'words.txt')).read().split('\n') if x.isalpha() and x.islower()]
    ws = ws[::40]
    n = len(ws) // 3
    return ['\n'.join(ws[k * n:k * n + 700]) + '\n' for k in range(3)]
