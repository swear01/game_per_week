# 2-13 寄給船長的信：信天翁號的通訊員失聯前寄給船長（當年的候補通訊員）的私人信件，官方沒有，交給調查小組。
# 每封信的格式一樣：開頭、船上近況、船長要他照填的四行報告、結尾。製氧機那一行一封比一封糟，是第三章的伏筆。
def letter(day, news, reactor, oxygen, garden, link, close):
    return f"""Dear Wei,

Day {day} out here. {news}

Ship report, the way you asked for it:
Reactor: {reactor}
Oxygen: {oxygen}
Greenhouse: {garden}
Link: {link}

{close} Say hello to everyone at the lab, and tell them we still read every message they send. Write back when you can.

Your friend,
Tom
Comms, Albatross
"""
T = [
 letter(1182, 'We crossed the orbit of Jupiter last week, and everyone stayed up to watch it slide past the window. It was smaller than I expected, a bright coin with four tiny moons lined up beside it. Ana says she has never seen the whole crew so quiet. Your packer is still doing its job, by the way. The files come out as small as ever, and nobody here has found a reason to change a single line of it.',
        'steady, a little above the plan.', 'normal.', 'the sweet potatoes are taking over the back wall.', 'clear most days, slow as always.',
        'I miss the noise of the lab more than I thought I would.'),
 letter(1236, 'Not much to tell this month, which is the best kind of month. Ana fixed the water pump with a part she printed herself, and we had a small party to celebrate. Somebody found a bag of real coffee hidden behind the spare filters, and nobody will say who put it there. I still think it was you, before we left.',
        'steady.', 'the generator made a strange noise on Tuesday. Probably nothing.', 'the sweet potatoes are taking over the side walls too.', 'clear, slow as always.',
        'I keep meaning to write longer letters, and then the day is gone.'),
 letter(1301, 'The days are getting longer, or at least they feel that way. We have started to sleep in shifts so that the quiet hours are always covered, and I like the night watch best. It is just me, the hum of the fans and the little light on the transmitter. I talk to it sometimes. I tell it to say hello to you.',
        'a little below the plan. The engineers think it is a sensor.', 'the generator stops for a minute now and then. We restart it by hand.', 'fine, but we turned the lamps down to save power.', 'clear, slow as always.',
        'Do not worry about the oxygen line. We know what we are doing.'),
 letter(1388, 'Short letter this time. A few of us have headaches in the evening, and Ana wants everyone in bed early. We are taking turns to sleep, which saves a little air. The captain says we will talk about the plan tomorrow. I will tell you about it in the next letter, if there is anything to tell.',
        'still dropping, slowly.', 'still the generator. It runs about half the time now.', 'the lamps are off at night.', 'clear, slow as always.',
        'Keep the packer as it is. It will be fine.'),
]
def cases(): return T
SYM = sorted(set(''.join(T)))
