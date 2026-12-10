SYM = [chr(65 + i) for i in range(26)]
# 1-2 轉一圈看到的星星：旋轉艙的星象感測器，每轉一圈依序看到同一串星星（一個字母一顆星，一圈裡不重複），轉了 n 圈
UNITS = [('PIVQXLEMAUZTK', 40), ('ZOWTHRAEYL', 55), ('FKGBSXCQY', 70), ('VMCABQHXNOD', 33)]
def cases():
    return [u * n for u, n in UNITS]
