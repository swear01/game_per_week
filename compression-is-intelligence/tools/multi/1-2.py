SYM = [chr(65 + i) for i in range(26)]
UNITS = [('QWERTYUIOPASD', 40), ('ZXCVBNMLKJ', 55), ('ASDFGHJKL', 70), ('QAZWSXEDC', 33)]
def cases():
    return [u * n for u, n in UNITS]
