T1 = """Song of the Late Ferry

Verse 1
The ferry leaves at half past nine,
the river is wide and the lamps are low.
We carry bread and a jar of wine,
and the wind says, come, let us go.

Chorus
Oh, row, row to the other shore,
the river is wide and the night is long.
Oh, row, row to the other shore,
and we will be home before the song.

Verse 2
The captain hums an old, old tune,
the water is black and the stars are few.
We follow the light of a thin new moon,
and the wind says, we will get through.

Chorus
Oh, row, row to the other shore,
the river is wide and the night is long.
Oh, row, row to the other shore,
and we will be home before the song.

Verse 3
The far town sleeps, the bells are still,
the gate is open and the road is clear.
We climb the stairs of the quiet hill,
and the wind says, we are here.

Chorus
Oh, row, row to the other shore,
the river is wide and the night is long.
Oh, row, row to the other shore,
and we will be home before the song.
"""
T2 = """Notice to all neighbours

Dear neighbour,

The town library will be closed on Monday 4 May for the spring cleaning. All books that are due on Monday may be returned on Tuesday 5 May without a fine. The reading room will be open as usual on Tuesday, and the children's room will be open as usual on Tuesday.

Dear neighbour,

The town library will be closed on Monday 11 May for the shelf check. All books that are due on Monday may be returned on Tuesday 12 May without a fine. The reading room will be open as usual on Tuesday, and the children's room will be open as usual on Tuesday.

Dear neighbour,

The town library will be closed on Monday 18 May for the new carpet. All books that are due on Monday may be returned on Tuesday 19 May without a fine. The reading room will be open as usual on Tuesday, and the children's room will be open as usual on Tuesday.

Dear neighbour,

The town library will be closed on Monday 25 May for the holiday. All books that are due on Monday may be returned on Tuesday 26 May without a fine. The reading room will be open as usual on Tuesday, and the children's room will be open as usual on Tuesday.

With thanks, the librarians
"""
T3 = """Pumpkin soup in six steps

Step 1. Peel the pumpkin and cut it into small cubes. Put the cubes in a large pot.
Step 2. Add one chopped onion and two cups of water. Stir the pot for two minutes.
Step 3. Heat the pot on a low fire for twenty minutes. Stir the pot for two minutes every five minutes.
Step 4. Turn off the fire and let the pot cool for ten minutes. Stir the pot for two minutes.
Step 5. Mix the soup until it is smooth. Add a little salt and a little pepper, and stir the pot for two minutes.
Step 6. Heat the pot on a low fire for five minutes. Pour the soup into a bowl and add a little cream.

Pumpkin soup with ginger in six steps

Step 1. Peel the pumpkin and cut it into small cubes. Put the cubes in a large pot.
Step 2. Add one chopped onion, a piece of ginger and two cups of water. Stir the pot for two minutes.
Step 3. Heat the pot on a low fire for twenty minutes. Stir the pot for two minutes every five minutes.
Step 4. Turn off the fire and let the pot cool for ten minutes. Stir the pot for two minutes.
Step 5. Mix the soup until it is smooth. Add a little salt and a little pepper, and stir the pot for two minutes.
Step 6. Heat the pot on a low fire for five minutes. Pour the soup into a bowl and add a little cream.
"""
T4 = """Bus timetable, line 12

Bus 12 leaves the station at 7:10 and arrives at the market at 7:25.
Bus 12 leaves the station at 7:40 and arrives at the market at 7:55.
Bus 12 leaves the station at 8:10 and arrives at the market at 8:25.
Bus 12 leaves the station at 8:40 and arrives at the market at 8:55.
Bus 12 leaves the station at 9:10 and arrives at the market at 9:25.
Bus 12 leaves the station at 9:40 and arrives at the market at 9:55.

Bus timetable, line 14

Bus 14 leaves the station at 7:20 and arrives at the harbour at 7:45.
Bus 14 leaves the station at 7:50 and arrives at the harbour at 8:15.
Bus 14 leaves the station at 8:20 and arrives at the harbour at 8:45.
Bus 14 leaves the station at 8:50 and arrives at the harbour at 9:15.
Bus 14 leaves the station at 9:20 and arrives at the harbour at 9:45.
Bus 14 leaves the station at 9:50 and arrives at the harbour at 10:15.

Bus timetable, line 21

Bus 21 leaves the station at 7:30 and arrives at the school at 7:40.
Bus 21 leaves the station at 8:30 and arrives at the school at 8:40.
Bus 21 leaves the station at 9:30 and arrives at the school at 9:40.
"""
def cases(): return [T1, T2, T3, T4]
SYM = sorted(set(''.join(cases())), key=lambda c: (c not in '\n ', c))
