def letter(co, num, meth, prod, story, days, date, firm, who, ref):
    return f"""Dear Sir or Madam,

We write on behalf of {co}, the owner of United States Patent No. {num}, which covers {meth}. It has come to our attention that your product, {prod}, makes use of this method. {story}

We believe that this use is not covered by any license. We invite you to contact us within {days} days so that the matter can be settled without the need for a court. If we do not hear from you by {date}, our client will have to consider all the steps that are open to it.

Please quote our reference {ref} in your reply.

Yours faithfully,
{who}
{firm}
"""
T = [
 letter('Brightline Data Corporation', '4,558,302', 'the dictionary method of coding strings of symbols', 'PicShow, a program for viewing and saving pictures',
  'Your program writes files in a format that was first made popular in 1987, and we have seen copies of them on many sites. The files are small only because the method is used.',
  60, 'the first of March 1995', 'Hale, Pruitt and Ngo', 'R. A. Pruitt', 'BDC/95/014'),
 letter('Calder Signal Works Limited', '5,016,009', 'the use of arithmetic coding with an adaptive table of odds', 'SnapPress, a tool for storing photographs in a small space',
  'You have said in your manual that the tool can save a photograph in a form that is ten percent smaller than the usual one. We do not think that this can be done without the method of our client.',
  45, 'the second of June 1996', 'Marsh, Okafor and Lind', 'T. Okafor', 'CSW/96/221'),
 letter('Meridian Sound Laboratories', '5,579,430', 'the splitting of sound into bands and the coding of each band with its own table', 'TuneBox, a program for playing and making music files',
  'The program lets any user turn a record into a file that is one tenth of the size, and the files are now passed from person to person by the thousand. Our client has never been paid for this.',
  30, 'the ninth of October 1998', 'Pell, Vance and Rowe', 'J. Vance', 'MSL/98/087'),
 letter('Harbor Lane Video Systems', '6,215,910', 'the coding of moving pictures by pointing back at parts of earlier frames', 'ClipMaker, a program for recording and sharing short films',
  'We have tested the program on a film of two minutes, and it saves the same parts of the picture again and again in the way that is described in the patent. This cannot be a chance.',
  90, 'the fifth of April 2002', 'Doyle, Santos and Wren', 'E. Santos', 'HLV/02/133'),
]
def cases(): return T
SYM = sorted(set(''.join(T)))
