# original prose for make_levels.py (plain ASCII)

HUFFMAN = """Every message is made of symbols, and some symbols turn up far more often than others. In an ordinary English letter the space and the letter e appear all the time, while q and z hide for pages at a stretch. If we write every symbol with the same number of bits, we pay as much for a rare z as for a common e, and that is wasteful. A better plan is to give short codes to the common symbols and long codes to the rare ones, so that the total length of the message shrinks.

There is one catch. When codes have different lengths, the receiver must still know where one code ends and the next one begins. The easy way out is to demand that no code is the beginning of any other code. Codes with this property are called prefix codes. If the code for e is 0 and the code for t is 10, then no other code may start with 0 or with 10, and the receiver can read the bits one at a time and stop the moment it has matched a whole code. No separators are needed.

In 1952 a student named David Huffman found a simple way to build the best possible prefix code for a given set of counts. His method builds a tree from the bottom up. First, count how many times each symbol occurs in the message. Treat every symbol as a small tree with a single leaf, and give each tree a weight equal to its count. Now repeat the following step. Pick the two trees with the smallest weights, join them under a new parent node, and give the parent a weight equal to the sum of its two children. Put the parent back among the trees and pick again. Each step turns two trees into one, so after enough steps only a single tree remains. That tree is the answer.

To read off the codes, start at the root and walk down to each leaf. Write 0 every time you go left and 1 every time you go right. The path to a leaf is the code for its symbol. Because symbols live only at the leaves, no path can be the beginning of another path, which is exactly the prefix property we wanted. Symbols that were merged late sit close to the root and get short codes. Symbols that were merged early sit deep in the tree and get long ones.

A small example makes this concrete. Suppose a message holds eight a's, four b's, two c's and two d's, sixteen symbols in all. The two smallest weights are 2 and 2, so we join c and d into a node of weight 4. Now the smallest weights are b with 4 and the new node with 4, and joining them gives a node of weight 8. Finally a with 8 meets that node of weight 8 and the root has weight 16. Reading down the tree, a gets the code 0, b gets 10, c gets 110 and d gets 111. The whole message costs 8 + 8 + 6 + 6 = 28 bits, where a fixed two-bit code would have cost 32.

When two weights tie, either choice gives a code of the same total length, but the sender and the receiver must agree on one rule so that they build the same tree. A common trick is to send only the length of each code instead of the whole tree. If the lengths are known, both sides can assign the actual bit patterns in a fixed order, shorter codes first and alphabetical order among equals. This is called a canonical code, and it makes the table at the front of the message much smaller.

Remember that the table costs bits too. For a very short message the table can be larger than the savings, and plain fixed-width codes win. For a long message the table is a tiny fraction of the total, and the saving grows with every symbol. That is why this kind of coding is worth using on large files and not worth using on a postcard."""

LZ_V1 = """Lesson 7: copying from the past

Most files say the same thing more than once. A letter repeats its greeting, a log repeats a line, a song repeats its chorus. The idea of the LZ77 method, published in 1977 by Abraham Lempel and Jacob Ziv, is to avoid writing a repeated piece a second time. Instead of writing it out again, we point back at the place where it already appeared.

A pointer has two numbers. The first is the distance: how many symbols back we must go. The second is the length: how many symbols to copy from there. The decoder keeps everything it has already written. When it meets a pointer, it steps back by the distance and copies the given number of symbols to the end of its output.

Here is a tiny example. We want to write the text: the cat sat on the mat. The first time we see each word we write it out letter by letter. When we reach the second the, we notice that the same three letters and a space appeared 15 symbols earlier. So instead of four symbols we write a pointer: go back 15, copy 4. Then we write the letter m. The last two letters, at, also appeared 15 symbols earlier, inside cat, so one more pointer finishes the job: go back 15, copy 2.

The length may be longer than the distance. This sounds strange, but it works, because the decoder copies one symbol at a time, and a symbol it has just written can be copied again straight away. Take the text abcabcabcabc. We write abc once, and then a single pointer says: go back 3, copy 9. A long run of one letter is the same trick with distance 1: write the letter once, then go back 1 and copy as many times as needed.

How does the encoder choose? It looks at a window of the most recent text. At each position it searches the window for the longest match with the text that comes next. If the longest match is very short, say one or two symbols, a pointer costs more than the symbols themselves, so the encoder writes a plain literal symbol instead. A bigger window finds more matches, but it takes longer to search.

To sum up this lesson: a literal is one symbol written as it is. A pointer is a pair, distance and length. The decoder needs nothing else, and it never has to search, which is why decoding is fast.
"""

LZ_EDITS = [
    ("Lesson 7: copying from the past", "Lesson 7: copying from the past (second edition)"),
    ("A letter repeats its greeting, a log repeats a line, a song repeats its chorus.",
     "A letter repeats its greeting, a ledger repeats a heading, a song repeats its chorus."),
    ("Take the text abcabcabcabc.", "Take the text xyzxyzxyzxyz."),
    ("We write abc once, and then", "We write xyz once, and then"),
    ("A bigger window finds more matches, but it takes longer to search.",
     "A bigger window finds more matches, but the encoder pays for it with a longer search and the pointers need more bits."),
    ("which is why decoding is fast.", "which is why decoding is so much faster than encoding."),
]

GZIP = """Compression tools have a history, and a good part of it is a history of people trying to stay clear of lawyers. In 1977 and 1978 Abraham Lempel and Jacob Ziv published two papers on how to compress a file by pointing back at text that had already been seen. Their ideas were published for anyone to read, and for years they were just good mathematics.

In 1984 Terry Welch described a variant of the second paper that was easy to put into hardware and software. It is known as LZW. The Unix program compress used it, and so did the GIF image format that spread across the early web. Then it turned out that a company held a patent covering the method, and in the nineties some of the people who had been using it for free received letters. Programmers who had never thought about patents began to look for a way out.

The way out was a pair of programs written by Jean-loup Gailly and Mark Adler in the early nineties. They wanted a free replacement for compress that produced smaller files and that nobody could take away from them. They called it gzip. It was released under the GNU license, and it was soon on every Unix machine in the world. The same two authors later wrote zlib, a small library that lets other programs read and write the same data, and that library now hides inside web browsers, game engines, operating systems and a very large number of image files.

The method inside gzip is called Deflate, and it was designed by Phil Katz for his archiver PKZIP. It is two older ideas working together. First, the text is turned into a stream of items by the pointer method. An item is either a literal symbol or a pointer made of a length and a distance. The window is 32 kilobytes, and a match may be between 3 and 258 symbols long. Second, the items are written with Huffman codes. One Huffman code covers the literal symbols and the match lengths together, so that a single table says what comes next. A second Huffman code covers the distances.

The surprising thing is how much this second step matters. A pointer written with plain fixed-width numbers is expensive, because the numbers are large. But some lengths are far more common than others, and some distances come up again and again, for example the width of a table row. When those are given short Huffman codes, the average pointer shrinks a lot. Pointers alone beat nothing, Huffman alone beats little, and the two together beat almost every simple method of their time.

The data is cut into blocks, and each block carries its own code tables, described very compactly by giving only the length of each code. The encoder may choose different tables for different parts of a file, which helps when the first half of a file looks nothing like the second half. If a block cannot be made smaller, the format also lets the encoder store it as it is, so that a file never grows by more than a few bytes.

The format was written down as a public specification in 1996, and the same compressed data can be read by programs written decades apart. That is why a picture saved in 1997 can still be opened today. The PNG image format uses Deflate, ZIP archives use it, and every time a web server sends a page in compressed form it is most likely the same old trick, a pointer to the past and a short code for the common pieces."""

ROMAJI = """Kyo wa asa kara ame ga futte imashita. Watashi wa chiisana eki no chikaku ni sunde ite, mainichi densha de machi e ikimasu. Eki no ojisan wa itsumo yasashii kao de kippu o utte imasu. Watashi ga mado no mae ni tatsu to, ojisan wa ohayo to iimasu. Watashi mo ohayo gozaimasu to kotaemasu.

Densha wa roku ji yonjuu go fun ni kimasu. Hito ga takusan noru no de, watashi wa itsumo doa no soba ni tachimasu. Mado no soto ni wa kawa ga mie, shiroi tori ga mizu no ue o tonde imasu. Kawa no mukou ni wa furui tera ga ari, asa no kiri no naka de shizuka ni yasunde iru yo na kanji desu.

Machi ni tsuku to, watashi wa mazu panya ni ikimasu. Panya no obasan wa watashi no namae o oboete ite, kao o miru to sugu ni anpan o hitotsu fukuro ni iremasu. Kyo mo watashi wa anpan to ocha o kaimashita. Obasan wa kono mae no ame no hanashi o shite, sorekara kodomo no hanashi o shimashita. Musuko-san wa tokyo de hataraite ite, natsu ni kaette kuru sou desu.

Watashi no shigoto wa chiisana yubinkyoku no uketsuke desu. Asa kara yoru made, tegami ya nimotsu o atsukaimasu. Okyaku-san wa mina shinsetsu na hito bakari de, tama ni omoi nimotsu o motte kuru hito ga imasu. Sono toki wa watashi ga tetsudatte, hitotsu hitotsu teinei ni hakobimasu. Tegami no ue ni kakareta namae o yomu no ga watashi wa suki desu. Kirei na ji mo ari, kuse no aru ji mo arimasu.

Hiru ni wa, yubinkyoku no ushiro no niwa de obento o tabemasu. Niwa ni wa chiisai ike ga atte, koi ga sansanbiki oyoide imasu. Watashi wa gohan no ichibu o ike ni nagete, koi ga atsumatte kuru no o nagamemasu. Tonari no tsukue no onna no hito mo itsumo isshoni kimasu, soshite futari de kyo no tenki ya yoru no gohan no hanashi o shimasu.

Gogo ni wa hito ga sukunaku narimasu. Watashi wa mado o akete, suzushii kaze o ireru to, kami ga yure, tsukue no ue no tegami ga sukoshi ugokimasu. Sono aida ni mo, yubinkyoku no mae o hito ga ittari kitari shite imasu. Kodomo ga hashitte, inu ga hoete, jitensha no beru ga naru to, machi no oto ga hitotsu ni natte kikoemasu.

Yugata ni shigoto ga owaru to, watashi wa mata densha ni norimasu. Kaeri no densha wa sukoshi iite, suwaru koto ga dekimasu. Watashi wa hon o hiraki, nagai monogatari o sukoshi dake yomimasu. Yume no naka de mo watashi wa densha ni notte ite, doko ka tooi machi e mukatte imasu.

Ie ni tsuku to, haha ga yuhan o tsukutte matte imasu. Kyo no yuhan wa sakana to misoshiru to gohan desu. Chichi wa mada kaette inai no de, watashi to haha wa saki ni tabemasu. Tabete iru aida, haha wa kyo atta koto o tazunemasu. Watashi wa anpan no hanashi to, ame no naka de mita shiroi tori no hanashi o shimasu. Haha wa warai nagara kiite kuremasu.

Yoru wa mado o akete, hoshi o mimasu. Ame wa mo yande, sora ga kirei ni hirete imasu. Watashi wa ashita mo onaji eki, onaji densha, onaji panya ni iku deshou. Demo onaji ichinichi wa hitotsu mo nai to omoimasu. Oyasumi nasai."""
