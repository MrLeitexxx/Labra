// Made by tool/generate_threads.dart from data/threads. Do not edit.

const dmcCsv = r'''
code,name,color
White,White,FCFBF8
B5200,Snow White,FFFFFF
Ecru,Ecru,F0EADA
150,Dusty Rose Ult Vy Dk,AB0249
151,Dusty Rose Vry Lt,F0CED4
152,Shell Pink Med Light,E2A099
153,Violet Very Light,E6CCD9
154,Grape Very Dark,572433
155,Blue Violet Med Dark,9891B6
156,Blue Violet Med Lt,A3AED1
157,Cornflower Blue Vy Lt,BBC3D9
158,Cornflower Blu M V D,4C526E
159,Blue Gray Light,C7CAD7
160,Blue Gray Medium,999FB7
161,Blue Gray,7880A4
162,Blue Ultra Very Light,DBECF5
163,Celadon Green Md,4D8361
164,Forest Green Lt,C8D8B8
165,Moss Green Vy Lt,EFF4A4
166,Moss Green Md Lt,C0C840
167,Yellow Beige V Dk,A77C49
168,Pewter Very Light,D1D1D1
169,Pewter Light,848484
208,Lavender Very Dark,835B8B
209,Lavender Dark,A37BA7
210,Lavender Medium,C39FC3
211,Lavender Light,E3CBE3
221,Shell Pink Vy Dk,883E43
223,Shell Pink Light,CC847C
224,Shell Pink Very Light,EBB7AF
225,Shell Pink Ult Vy Lt,FFDFD5
300,Mahogany Vy Dk,6F2F00
301,Mahogany Med,B35F2B
304,Red Medium,B71F33
307,Lemon,FDED54
309,Rose Dark,BA4A4A
310,Black,000000
311,Wedgewood Ult VyDk,1C5066
312,Baby Blue Very Dark,35668B
315,Antique Mauve Md Dk,814952
316,Antique Mauve Med,B7737F
317,Pewter Gray,6C6C6C
318,Steel Gray Lt,ABABAB
319,Pistachio Grn Vy Dk,205F2E
320,Pistachio Green Med,69885A
321,Red,C72B3B
322,Baby Blue Dark,5A8FB8
326,Rose Very Dark,B33B4B
327,Violet Dark,633666
333,Blue Violet Very Dark,5C5478
334,Baby Blue Medium,739FC1
335,Rose,EE546E
336,Navy Blue,253B73
340,Blue Violet Medium,ADA7C7
341,Blue Violet Light,B7BFDD
347,Salmon Very Dark,BF2D2D
349,Coral Dark,D21035
350,Coral Medium,E04848
351,Coral,E96A67
352,Coral Light,FD9C97
353,Peach,FED7CC
355,Terra Cotta Dark,984436
356,Terra Cotta Med,C56A5B
367,Pistachio Green Dk,617A52
368,Pistachio Green Lt,A6C298
369,Pistachio Green Vy Lt,D7EDCC
370,Mustard Medium,B89D64
371,Mustard,BFA671
372,Mustard Lt,CCB784
400,Mahogany Dark,8F430F
402,Mahogany Vy Lt,F7A777
407,Desert Sand Med,BB8161
413,Pewter Gray Dark,565656
414,Steel Gray Dk,8C8C8C
415,Pearl Gray,D3D3D6
420,Hazelnut Brown Dk,A07042
422,Hazelnut Brown Lt,C69F7B
433,Brown Med,7A451F
434,Brown Light,985E33
435,Brown Very Light,B87748
436,Tan,CB9051
437,Tan Light,E4BB8E
444,Lemon Dark,FFD600
445,Lemon Light,FFFB8B
451,Shell Gray Dark,917B73
452,Shell Gray Med,C0B3AE
453,Shell Gray Light,D7CECB
469,Avocado Green,72843C
470,Avocado Grn Lt,94AB4F
471,Avocado Grn V Lt,AEBF79
472,Avocado Grn U Lt,D8E498
498,Red Dark,A7132B
500,Blue Green Vy Dk,044D33
501,Blue Green Dark,396F52
502,Blue Green,5B9071
503,Blue Green Med,7BAC94
504,Blue Green Vy Lt,C4DECC
505,Jade Green,338362
517,Wedgewood Dark,3B768F
518,Wedgewood Light,4F93A7
519,Sky Blue,7EB1C8
520,Fern Green Dark,666D4F
522,Fern Green,969E7E
523,Fern Green Lt,ABB197
524,Fern Green Vy Lt,C4CDAC
535,Ash Gray Vy Lt,636458
543,Beige Brown Ult Vy Lt,F2E3CE
550,Violet Very Dark,5C184E
552,Violet  Medium,803A6B
553,Violet,A3638B
554,Violet Light,DBB3CB
561,Celadon Green VD,2C6A45
562,Jade Medium,53976A
563,Jade Light,8FC098
564,Jade Very Light,A7CDAF
580,Moss Green Dk,888D33
581,Moss Green,A7AE38
597,Turquoise,5BA3B3
598,Turquoise Light,90C3CC
600,Cranberry Very Dark,CD2F63
601,Cranberry Dark,D1286A
602,Cranberry Medium,E24874
603,Cranberry,FFA4BE
604,Cranberry Light,FFB0BE
605,Cranberry Very Light,FFC0CD
606,Orange-Red Bright,FA3203
608,Burnt Orange Bright,FD5D35
610,Drab Brown Dk,796047
611,Drab Brown,967656
612,Drab Brown Lt,BC9A78
613,Drab Brown V Lt,DCC4AA
632,Desert Sand Ult Vy Dk,875539
640,Beige Gray Vy Dk,857B61
642,Beige Gray Dark,A49878
644,Beige Gray Med,DDD8CB
645,Beaver Gray Vy Dk,6E655C
646,Beaver Gray Dk,877D73
647,Beaver Gray Med,B0A69C
648,Beaver Gray Lt,BCB4AC
666,Bright Red,E31D42
676,Old Gold Lt,E5CE97
677,Old Gold Vy Lt,F5ECCB
680,Old Gold Dark,BC8D0E
699,Green,056517
700,Green Bright,07731B
701,Green Light,3F8F29
702,Kelly Green,47A72F
703,Chartreuse,7BB547
704,Chartreuse Bright,9ECF34
712,Cream,FFFBEF
718,Plum,9C2462
720,Orange Spice Dark,E55C1F
721,Orange Spice Med,F27842
722,Orange Spice Light,F7976F
725,Topaz Med Lt,FFC840
726,Topaz Light,FDD755
727,Topaz Vy Lt,FFF1AF
728,Topaz,E4B468
729,Old Gold Medium,D0A53E
730,Olive Green V Dk,827B30
731,Olive Green Dk,938B37
732,Olive Green,948C36
733,Olive Green Md,BCB34C
734,Olive Green Lt,C7C077
738,Tan Very Light,ECCC9E
739,Tan Ult Vy Lt,F8E4C8
740,Tangerine,FF8B00
741,Tangerine Med,FFA32B
742,Tangerine Light,FFBF57
743,Yellow Med,FED376
744,Yellow Pale,FFE793
745,Yellow Pale Light,FFE9AD
746,Off White,FCFCEE
747,Peacock Blue Vy Lt,E5FCFD
754,Peach Light,F7CBBF
758,Terra Cotta Vy Lt,EEAA9B
760,Salmon,F5ADAD
761,Salmon Light,FFC9C9
762,Pearl Gray Vy Lt,ECECEC
772,Yellow Green Vy Lt,E4ECD4
775,Baby Blue Very Light,D9EBF1
776,Pink Medium,FCB0B9
777,Raspberry Very Dark,913546
778,Antique Mauve Vy Lt,DFB3BB
779,Cocoa Dark,624B45
780,Topaz Ultra Vy Dk,94631A
781,Topaz Very Dark,A26D20
782,Topaz Dark,AE7720
783,Topaz Medium,CE9124
791,Cornflower Blue V D,464563
792,Cornflower Blue Dark,555B7B
793,Cornflower Blue Med,707DA2
794,Cornflower Blue Light,8F9CC1
796,Royal Blue Dark,11416D
797,Royal Blue,13477D
798,Delft Blue Dark,466A8E
799,Delft Blue Medium,748EB6
800,Delft Blue Pale,C0CCDE
801,Coffee Brown Dk,653919
803,Baby Blue Ult Vy Dk,2C597C
806,Peacock Blue Dark,3D95A5
807,Peacock Blue,64ABBA
809,Delft Blue,94A8C6
813,Blue Light,A1C2D7
814,Garnet Dark,7B001B
815,Garnet Medium,87071F
816,Garnet,970B23
817,Coral Red Very Dark,BB051F
818,Baby Pink,FFDFD9
819,Baby Pink Light,FFEEEB
820,Royal Blue Very Dark,0E365C
822,Beige Gray Light,E7E2D3
823,Navy Blue Dark,213063
824,Blue Very Dark,396987
825,Blue Dark,4781A5
826,Blue Medium,6B9EBF
827,Blue Very Light,BDDDED
828,Sky Blue Vy Lt,C5E8ED
829,Golden Olive Vy Dk,7E6B42
830,Golden Olive Dk,8D784B
831,Golden Olive Md,AA8F56
832,Golden Olive,BD9B51
833,Golden Olive Lt,C8AB6C
834,Golden Olive Vy Lt,DBBE7F
838,Beige Brown Vy Dk,594937
839,Beige Brown Dk,675541
840,Beige Brown Med,9A7C5C
841,Beige Brown Lt,B69B7E
842,Beige Brown Vy Lt,D1BAA1
844,Beaver Gray Ult Dk,484848
869,Hazelnut Brown V Dk,835E39
890,Pistachio Grn Ult V D,174923
891,Carnation Dark,FF5773
892,Carnation Medium,FF798C
893,Carnation Light,FC90A2
894,Carnation Very Light,FFB2BB
895,Hunter Green Vy Dk,1B5300
898,Coffee Brown Vy Dk,492A13
899,Rose Medium,F27688
900,Burnt Orange Dark,D15807
902,Garnet Very Dark,822637
904,Parrot Green V Dk,557822
905,Parrot Green Dk,628A28
906,Parrot Green Md,7FB335
907,Parrot Green Lt,C7E666
909,Emerald Green Vy Dk,156F49
910,Emerald Green Dark,187E56
911,Emerald Green Med,189065
912,Emerald Green Lt,1B9D6B
913,Nile Green Med,6DAB77
915,Plum Dark,820043
917,Plum Medium,9B1359
918,Red‑Copper Dark,82340A
919,Red‑Copper,A64510
920,Copper Med,AC5414
921,Copper,C66218
922,Copper Light,E27323
924,Gray Green Vy Dark,566A6A
926,Gray Green Med,98AEAE
927,Gray Green Light,BDCBCB
928,Gray Green Vy Lt,DDE3E3
930,Antique Blue Dark,455C71
931,Antique Blue Medium,6A859E
932,Antique Blue Light,A2B5C6
934,Avocado Grn Black,313919
935,Avocado Green Dk,424D21
936,Avocado Grn V Dk,4C5826
937,Avocado Green Md,627133
938,Coffee Brown Ult Dk,361F0E
939,Navy Blue Very Dark,1B2853
943,Green Bright Md,3D9384
945,Tawny,FBD5BB
946,Burnt Orange Med,EB6307
947,Burnt Orange,FF7B4D
948,Peach Very Light,FEE7DA
950,Desert Sand Light,EED3C4
951,Tawny Light,FFE2CF
954,Nile Green,88BA91
955,Nile Green Light,A2D6AD
956,Geranium,FF9191
957,Geranium Pale,FDB5B5
958,Sea Green Dark,3EB6A1
959,Sea Green Med,59C7B4
961,Dusty Rose Dark,CF7373
962,Dusty Rose Medium,E68A8A
963,Dusty Rose Ult Vy Lt,FFD7D7
964,Sea Green Light,A9E2D8
966,Jade Ultra Vy Lt,B9D7C0
967,Apricot Very Light,FFDED5
970,Pumpkin Light,F78B13
971,Pumpkin,F67F00
972,Canary Deep,FFB515
973,Canary Bright,FFE300
975,Golden Brown Dk,914F12
976,Golden Brown Med,C28142
977,Golden Brown Light,DC9C56
986,Forest Green Vy Dk,405230
987,Forest Green Dk,587141
988,Forest Green Med,738B5B
989,Forest Green,8DA675
991,Aquamarine Dk,477B6E
992,Aquamarine Lt,6FAE9F
993,Aquamarine Vy Lt,90C0B4
995,Electric Blue Dark,2696B6
996,Electric Blue Medium,30C2EC
3011,Khaki Green Dk,898A58
3012,Khaki Green Md,A6A75D
3013,Khaki Green Lt,B9B982
3021,Brown Gray Vy Dk,4F4B41
3022,Brown Gray Med,8E9078
3023,Brown Gray Light,B1AA97
3024,Brown Gray Vy Lt,EBEAE7
3031,Mocha Brown Vy Dk,4B3C2A
3032,Mocha Brown Med,B39F8B
3033,Mocha Brown Vy Lt,E3D8CC
3041,Antique Violet Medium,956F7C
3042,Antique Violet Light,B79DA7
3045,Yellow Beige Dk,BC966A
3046,Yellow Beige Md,D8BC9A
3047,Yellow Beige Lt,E7D6C1
3051,Green Gray Dk,5F6648
3052,Green Gray Md,889268
3053,Green Gray,9CA482
3064,Desert Sand,C48E70
3072,Beaver Gray Vy Lt,E6E8E8
3078,Golden Yellow Vy Lt,FDF9CD
3325,Baby Blue Light,B8D2E6
3326,Rose Light,FBADB4
3328,Salmon Dark,E36D6D
3340,Apricot Med,FF836F
3341,Apricot,FCAB98
3345,Hunter Green Dk,1B5915
3346,Hunter Green,406A3A
3347,Yellow Green Med,71935C
3348,Yellow Green Lt,CCD9B1
3350,Dusty Rose Ultra Dark,BC4365
3354,Dusty Rose Light,E4A6AC
3362,Pine Green Dk,5E6B47
3363,Pine Green Md,728256
3364,Pine Green,83975F
3371,Black Brown,1E1108
3607,Plum Light,C54989
3608,Plum Very Light,EA9CC4
3609,Plum Ultra Light,F4AED5
3685,Mauve Very Dark,881531
3687,Mauve,C96B70
3688,Mauve Medium,E7A9AC
3689,Mauve Light,FBBFC2
3705,Melon Dark,FF7992
3706,Melon Medium,FFADBC
3708,Melon Light,FFCBD5
3712,Salmon Medium,F18787
3713,Salmon Very Light,FFE2E2
3716,Dusty Rose Med Vy Lt,FFBDBD
3721,Shell Pink Dark,A14B51
3722,Shell Pink Med,BC6C64
3726,Antique Mauve Dark,9B5B66
3727,Antique Mauve Light,DBA9B2
3731,Dusty Rose Very Dark,DA6783
3733,Dusty Rose,E8879B
3740,Antique Violet Dark,785762
3743,Antique Violet Vy Lt,D7CBD3
3746,Blue Violet Dark,776B98
3747,Blue Violet Vy Lt,D3D7ED
3750,Antique Blue Very Dk,384C5E
3752,Antique Blue Very Lt,C7D1DB
3753,Antique Blue Ult Vy Lt,DBE2E9
3755,Baby Blue,93B4CE
3756,Baby Blue Ult Vy Lt,EEFCFC
3760,Wedgewood Med,3E85A2
3761,Sky Blue Light,ACD8E2
3765,Peacock Blue Vy Dk,347F8C
3766,Peacock Blue Light,99CFD9
3768,Gray Green Dark,657F7F
3770,Tawny Vy Light,FFEEE3
3771,Terra Cotta Ult Vy Lt,F4BBA9
3772,Desert Sand Vy Dk,A06C50
3773,Desert Sand Dark,B67552
3774,Desert Sand Vy Lt,F3E1D7
3776,Mahogany Light,CF7939
3777,Terra Cotta Vy Dk,863022
3778,Terra Cotta Light,D98978
3779,Rosewood Ult Vy Lt,F8CAC8
3781,Mocha Brown Dk,6B5743
3782,Mocha Brown Lt,D2BCA6
3787,Brown Gray Dark,625D50
3790,Beige Gray Ult Dk,7F6A55
3799,Pewter Gray Vy Dk,424242
3801,Melon Very Dark,E74967
3802,Antique Mauve Vy Dk,714149
3803,Mauve Dark,AB3357
3804,Cyclamen Pink Dark,E02876
3805,Cyclamen Pink,F3478B
3806,Cyclamen Pink Light,FF8CAE
3807,Cornflower Blue,60678C
3808,Turquoise Ult Vy Dk,366970
3809,Turquoise Vy Dark,3F7C85
3810,Turquoise Dark,488E9A
3811,Turquoise Very Light,BCE3E6
3812,Sea Green Vy Dk,2F8C84
3813,Blue Green Lt,B2D4BD
3814,Aquamarine,508B7D
3815,Celadon Green Dk,477759
3816,Celadon Green,65A57D
3817,Celadon Green Lt,99C3AA
3818,Emerald Grn Ult V Dk,115A3B
3819,Moss Green Lt,E0E868
3820,Straw Dark,DFB65F
3821,Straw,F3CE75
3822,Straw Light,F6DC98
3823,Yellow Ultra Pale,FFFDE3
3824,Apricot Light,FECDC2
3825,Pumpkin Pale,FDBD96
3826,Golden Brown,AD7239
3827,Golden Brown Pale,F7BB77
3828,Hazelnut Brown,B78B61
3829,Old Gold Vy Dark,A98204
3830,Terra Cotta,B95544
3831,Raspberry Dark,B32F48
3832,Raspberry Medium,DB556E
3833,Raspberry Light,EA8699
3834,Grape Dark,72375D
3835,Grape Medium,946083
3836,Grape Light,BA91AA
3837,Lavender Ultra Dark,6C3A6E
3838,Lavender Blue Dark,5C7294
3839,Lavender Blue Med,7B8EAB
3840,Lavender Blue Light,B0C0DA
3841,Baby Blue Pale,CDDFED
3842,Wedgewood Vry Dk,32667C
3843,Electric Blue,14AAD0
3844,Turquoise Bright Dark,12AEBA
3845,Turquoise Bright Med,04C4CA
3846,Turquoise Bright Light,06E3E6
3847,Teal Green Dark,347D75
3848,Teal Green Med,559392
3849,Teal Green Light,52B3A4
3850,Green Bright Dk,378477
3851,Green Bright Lt,49B3A1
3852,Straw Very Dark,CD9D37
3853,Autumn Gold Dk,F29746
3854,Autumn Gold Med,F2AF68
3855,Autumn Gold Lt,FAD396
3856,Mahogany Ult Vy Lt,FFD3B5
3857,Rosewood Dark,68251A
3858,Rosewood Med,964A3F
3859,Rosewood Light,BA8B7C
3860,Cocoa,7D5D57
3861,Cocoa Light,A68881
3862,Mocha Beige Dark,8A6E4E
3863,Mocha Beige Med,A4835C
3864,Mocha Beige Light,CBB69C
3865,Winter White,F9F7F1
3866,Mocha Brn Ult Vy Lt,FAF6F0
01,White Tin,E1E0E0
02,Tin,C2C2C2
03,Tin Medium,A2A1A5
04,Tin Dark,6C686C
05,Driftwood Light,DED1C2
06,Driftwood Medium Light,C8B6AA
07,Driftwood,A08978
08,Driftwood Dark,614B3B
09,Cocoa Very Dark,473433
10,Tender Green Very Light,EEEABF
11,Tender Green Light,E4DB6E
12,Tender Green,CFCB44
13,Nile Green Medium Light,9EC697
14,Apple Green Pale,E2ECAD
15,Apple Green,D0DA81
16,Chartreuse Light,B8C94E
17,Yellow Plum Light,ECD256
18,Yellow Plum,E7CC3C
19,Autumn Medium Light,FBD77B
20,Shrimp,FBCBA8
21,Alizarin Light,C57760
22,Alizarin,B8433A
23,Apple Blossom,F8E6E5
24,White Lavender,E8D8E3
25,Lavender Ultra Light,D3CAD8
26,Lavender Pale,C9C6DD
27,White Violet,DCD9DF
28,Eggplant Medium Light,7C7089
29,Eggplant,392A41
30,Blueberry Medium Light,938CB6
31,Blueberry,4E4D7B
32,Blueberry Dark,3D3D66
33,Fuchsia,964F85
34,Fuchsia Dark,812D63
35,Fuchsia Very Dark,5F193E
''';

const anchorCsv = r'''
code,name,color
1,Snow White,FFFFFF
2,White,EDECED
6,Salmon Very Light,EBB1A7
8,Salmon Light,E48D8A
9,Salmon Medium Light,DB7475
10,Salmon Medium,D54B4F
11,Salmon Medium Dark,D4483D
13,Salmon Dark,940807
19,Burgundy Medium,84031A
20,Burgundy Medium Dark,580514
22,Burgundy Very Dark,3C0510
23,Carnation Ultra Light,EBB2BA
24,Carnation Very Light,E18C9A
25,Carnation Light,D75D7C
26,Carnation Medium Light,DA4B71
27,Carnation Medium,DA466C
28,Carnation Medium Dark,D53155
29,Carnation Dark,BF071C
31,Blush Light,DD5978
33,Blush Medium,DB334A
35,Blush Dark,D82333
36,Blossom Pink Light,D67985
38,Blossom Pink Medium,D72D4C
39,Blossom Pink Dark,A70B1A
40,Carmine Rose Light,D72E59
41,Carmine Rose Medium Light,CD173D
42,Carmine Rose Medium,A2071D
43,Carmine Rose Medium Dark,67040D
44,Carmine Rose Dark,470307
45,Carmine Rose Very Dark,3D0307
46,Crimson Red,AC0316
47,Carmine Red,800319
48,China Rose Very Light,E1B5C4
49,China Rose Light,D393A7
50,China Rose Medium,DC6792
52,China Rose Medium Dark,850E4F
54,China Rose Dark,8B1052
55,Beauty Rose Light,D8497A
57,Beauty Rose Medium,C41749
59,China Rose,7C1216
60,Magenta Light,D06A94
62,Magenta Medium,BE2E69
63,Magenta Dark,AC0E3E
65,Antique Rose Very Dark,74102A
66,Raspberry Light,D46091
68,Raspberry Medium Light,B13973
69,Raspberry Medium,6F072B
70,Raspberry Dark,350C2F
72,Raspberry Very Dark,2F0922
73,Antique Rose Very Light,DAA3B7
74,Antique Rose Light,D07B97
75,Antique Rose Medium Light,C45479
76,Antique Rose Medium,B03356
77,Antique Rose Medium Dark,7F133E
78,Antique Rose Dark,6F0D30
85,Orchid Light,B76D9C
86,Orchid Medium Light,A74480
87,Orchid Medium,A22B6C
88,Orchid Medium Dark,860F50
89,Orchid Dark,8C1153
90,Plum Light,9B588B
92,Plum Medium,671B60
94,Plum Dark,500C43
95,Violet Very Light,C78FB2
96,Violet Light,B1548B
97,Violet Medium Light,88447F
98,Violet Medium,743576
99,Violet,6E2B6D
100,Violet Medium Dark,571B5D
101,Violet Dark,3A124E
102,Violet Very Dark,230E40
103,Plum Very Light,D5AECA
108,Lavender Light,A28BB7
109,Lavender Medium Light,705994
110,Lavender Medium,523983
111,Lavender Medium Dark,371B64
112,Lavender Dark,271458
117,Thistle Light,5D7EB6
118,Thistle Medium,444C92
119,Thistle Dark,232675
120,Blueberry Light,94B1D3
121,Blueberry Medium Light,4E669F
122,Blueberry Medium,213870
123,Blueberry Dark,0B1C4E
127,Indigo,090D20
128,Cobalt Blue Light,AFC5DD
129,Cobalt Blue,638CBC
130,Cobalt Blue Medium Light,5272AE
131,Cobalt Blue Medium,2B3F85
132,Cobalt Blue Medium Dark,043683
133,Cobalt Blue Dark,022D76
134,Cobalt Blue Very Dark,021E57
136,Wedgewood Light,35609C
137,Wedgewood Medium,1A3D86
139,Wedgewood Dark,012A6C
140,Copen Blue Light,5A81B6
142,Copen Blue Medium,194A95
143,Copen Blue Dark,022E7A
144,Delft Blue Very Light,83A9CF
145,Delft Blue Light,5A7AB0
146,Delft Blue,255BA3
147,Delft Blue Medium Light,0C367F
148,Delft Blue Medium,0B1F51
149,Delft Blue Medium Dark,011242
150,Delft Blue Dark,021238
152,Delft Blue Very Dark,050D26
158,Sapphire Very Light,A1B6AE
159,Sapphire Light,799CC4
160,Sapphire Medium Light,76A3CD
161,Sapphire Medium,32679D
162,Sapphire Medium Dark,013C74
164,Sapphire Dark,012E64
167,Surf Blue Very Light,619FA7
168,Surf Blue Light,357C9A
169,Surf Blue Medium,015683
170,Surf Blue Dark,014165
175,Ocean Blue Light,7796C5
176,Ocean Blue,4B619C
177,Ocean Blue Medium,293578
178,Ocean Blue Dark,0C2766
185,Sea Green Light,82BFB9
186,Sea Green Medium Light,4FA49C
187,Sea Green Medium,228C7A
188,Sea Green Medium Dark,026D66
189,Sea Green Dark,02685A
203,Mint Green Light,6BA478
204,Mint Green Medium,5B9B71
205,Mint Green Dark,207248
206,Spruce Light,7CB08D
208,Spruce Medium Light,457D52
209,Spruce,387D50
210,Spruce Medium,1C6130
211,Spruce Medium Dark,0E562F
212,Spruce Dark,054721
213,Juniper Very Light,ACC5AB
214,Juniper Light,739E76
215,Juniper Medium Light,4A7C57
216,Juniper Medium,31634C
217,Juniper Medium Dark,235339
218,Juniper Dark,113E25
225,Emerald Light,6F9F5C
226,Emerald Medium Light,4E8D47
227,Emerald Medium,07632A
228,Emerald Medium Dark,01541B
229,Emerald Dark,01551B
230,Mint Green Very Dark,024E35
231,Rose Grey Light,B7A6A2
232,Rose Grey Medium,898281
233,Rose Grey,6B5D62
234,Charcoal Grey Light,B9BBB8
235,Charcoal Grey Medium,585E6D
236,Charcoal Grey Dark,30333C
238,Spring Green Medium,598E31
239,Spring Green Dark,1C6317
240,Grass Green Light,C6DFB8
241,Grass Green,5A9A70
242,Grass Green Medium Light,669B5D
243,Grass Green Medium,5C9058
244,Grass Green Medium Dark,347B3A
245,Grass Green Dark,07561D
246,Grass Green Very Dark,013D12
253,Parrot Green Very Light,C1D17A
254,Parrot Green Light,A7B953
255,Parrot Green Medium Light,5F7D1B
256,Parrot Green Medium,426F19
257,Parrot Green Medium Dark,235F17
258,Parrot Green Dark,245F17
259,Loden Green Very Light,CADBAD
260,Loden Green Light,C2C5A8
261,Loden Green Medium Light,60864B
262,Loden Green Medium,384E25
263,Loden Green Dark,243D1B
264,Avocado Very Light,9AAF72
265,Avocado Light,82984E
266,Avocado Medium Light,597629
267,Avocado Medium,435815
268,Avocado Medium Dark,25531A
269,Avocado Dark,112708
271,Soft Carnation,ECD6D9
273,Stone Grey Dark,302C24
274,Blue Mist Light,96A8A4
275,Citrus Ultra Light,F1E7AB
276,Pearl,D6C4A9
277,Desert Very Dark,603A11
278,Olive Green Light,D0CB55
279,Olive Green Medium Light,949F28
280,Olive Green Medium,7A721C
281,Olive Green Dark,3D510F
288,Canary Yellow Light,EDD552
289,Canary Yellow Medium Light,EECE3E
290,Canary Yellow Medium,F5C304
291,Canary Yellow Dark,F5C404
292,Jonquil Very Light,E8DB85
293,Jonquil Light,EED861
295,Jonquil Medium Light,EBC843
297,Jonquil Medium,EFB415
298,Jonquil Dark,ECA40A
300,Citrus Light,F0D477
301,Citrus,ECC03E
302,Citrus Medium Light,E89723
303,Citrus Medium,E17607
304,Citrus Dark,DC5003
305,Topaz Light,E7B332
306,Topaz Medium Light,C17B1E
307,Topaz Medium,A75A11
308,Topaz Medium Dark,8C400D
309,Topaz Dark,682607
310,Topaz Very Dark,4C1807
311,Tangerine Very Light,E0AB63
313,Tangerine Light,E29046
314,Tangerine Medium Light,DF6019
316,Tangerine Dark,DB3A0A
323,Apricot Light,DE5835
324,Apricot Medium,D4340F
326,Apricot Dark,951808
328,Melon Light,DF6056
329,Melon Medium,DD472D
330,Melon Dark,DD391A
332,Blaze Light,DD2A0C
333,Blaze Medium Light,DC220A
334,Blaze Medium,B80317
335,Blaze Dark,CB0209
336,Terra Cotta Light,CF8267
337,Terra Cotta Medium Light,B9583D
338,Terra Cotta,A8391F
339,Terra Cotta Medium,90240F
340,Terra Cotta Medium Dark,6D1809
341,Terra Cotta Dark,64170A
342,Lilac Light,BBA6C9
343,Slate Blue,7A91A7
347,Bark Light,BA784C
349,Bark Medium,833015
351,Bark Medium Dark,5D1407
352,Bark Dark,4A0E07
355,Mocha Medium,62210D
357,Mocha Dark,3F1A0E
358,Coffee,482613
359,Coffee Medium,33180C
360,Coffee Dark,35180C
361,Nutmeg Light,D8AB64
362,Nutmeg Medium Light,BC7B34
363,Nutmeg Medium,BA6C23
365,Nutmeg Dark,7B3309
366,Spice Very Light,D4AD7C
367,Spice Light,CC9E66
368,Spice Medium Light,B87B4D
369,Spice Medium,8D4B23
370,Spice Medium Dark,6A2C10
371,Spice Dark,5E230E
372,Desert Light,C5A980
373,Desert Medium,B18952
374,Desert Medium Dark,7A4726
375,Desert Dark,634124
376,Fawn Light,AE927E
378,Fawn Medium,7F5743
379,Fawn Dark,6D4432
380,Fudge,2E150C
381,Fudge Medium,26100A
382,Fudge Dark,140705
386,Citrus Very Light,F2DE8F
387,Ecru,D4BFA4
388,Ecru Medium,BEAA8F
390,Linen Light,C8B79E
391,Linen,B7A28A
392,Linen Medium,8E7C65
393,Linen Dark,594A3E
397,Grey Light,CCCABE
398,Grey,978F90
399,Grey Medium Light,868185
400,Grey Medium,4A4D5C
401,Grey Dark,242326
403,Black,0A0608
410,Electric Blue Dark,015FAE
433,Ice Blue,0C89CB
681,Forest Dark,33451D
683,Turf Green,062E19
778,Flesh Light,D4B29A
779,Blue Mist Medium Dark,274F5C
830,Sierra Very Light,B2AA9A
831,Sierra Light,968972
832,Sierra Medium,756443
842,Fern Green Light,ABAE7E
843,Fern Green,777C3A
844,Fern Green Medium,56561E
845,Fern Green Medium Dark,42471C
846,Fern Green Dark,1B2508
847,Blue Mist Very Light,ACBBB3
848,Blue Mist,849999
849,Blue Mist Medium Light,859A9A
850,Blue Mist Medium,43656F
851,Blue Mist Dark,42636D
852,Turf Very Light,D2C696
853,Turf Light,949066
854,Turf Medium Light,867741
855,Turf Medium,887842
856,Turf Dark,56551B
858,Laurel Green Light,7D8869
859,Laurel Green,65764E
860,Laurel Green Medium Light,4E613B
861,Laurel Green Medium,325026
862,Laurel Green Dark,213A1F
868,Flesh Medium,C38469
869,Amethyst Light,9F8F9C
870,Amethyst,7E6685
871,Amethyst Medium Light,412842
872,Amethyst Medium,3A233D
873,Amethyst Dark,271121
874,Saffron Medium,C6A165
875,Pine Light,729C7F
876,Pine,487761
877,Pine Medium,356755
878,Pine Medium Dark,1E5035
879,Pine Dark,06432D
880,Copper Light,D1BBA8
881,Copper,D0B59D
882,Copper Medium Light,BE836A
883,Copper Medium,8F4830
884,Copper Dark,7E2610
885,Sand Stone Light,DBCEA6
886,Sand Stone,BBB270
887,Sand Stone Medium Light,A39753
888,Sand Stone Medium,684D24
889,Sand Stone Medium Dark,48270F
890,Brass Light,CA984D
891,Brass,C9984D
892,Rose Wine Light,D5B7AC
893,Rose Wine,CD9794
894,Rose Wine Medium Light,C27174
895,Rose Wine Medium,BD5560
896,Rose Wine Dark,701D26
897,Rose Wine Very Dark,4D0811
898,Sierra,624B2D
899,Tawny Light,AB9582
900,Pewter Light,A1A294
901,Brass Medium,84400C
903,Tawny Medium,715F41
904,Tawny,54402E
905,Tawny Dark,3A281B
906,Brass Dark,462F18
907,Saffron Dark,976F13
914,Flesh Medium Dark,8E5948
920,Denim Light,708C96
921,Denim Medium,3F606E
922,Denim Dark,254551
923,Emerald Very Dark,00360E
924,Olive Green Very Dark,34410C
925,Tangerine Very Dark,DA2C09
926,Ecru Very Light,DED2C4
928,Larkspur Light,8CB7BA
933,Fawn Very Light,C8B4A1
936,Fawn Very Dark,40190F
939,Stormy Blue Medium,4E6B97
940,Stormy Blue Medium Dark,244387
941,Stormy Blue Very Dark,152E6B
942,Wheat Light,DBBA90
943,Wheat Medium,AA7640
944,Wheat Dark,582B10
945,Harvest Medium,988C51
956,Harvest Light,BAB38F
968,Wineberry Light,CFA2AA
969,Wineberry Medium,BF859B
970,Wineberry Medium Dark,8C2C4D
972,Wineberry Dark,680731
975,Sea Blue Light,93B2C3
976,Sea Blue Medium Light,7C9AB0
977,Sea Blue Medium,3B669C
978,Sea Blue Medium Dark,3A6090
979,Sea Blue Dark,194377
1001,Antique Gold Medium,A63E0B
1002,Antique Gold Light,C35315
1003,Amberglow,B04425
1004,Apricot Very Dark,801909
1005,Cherry Red Medium,640314
1006,Cherry Red,7A0319
1007,Chicory Dark,754237
1008,Chicory Medium,AB7D68
1009,Copper Very Light,E6D9BA
1010,Cinnamon Very Light,DEC3AA
1011,Flesh Very Light,E4CDB6
1012,Chicory Light,DAB99E
1013,Brick Medium,92432E
1014,Brick Very Dark,760F09
1015,Brick Ultra Dark,620407
1016,Antique Mauve Light,AC6F84
1017,Antique Mauve Medium,A25D72
1018,Antique Mauve Dark,733743
1019,Antique Mauve Very Dark,582125
1020,Peony Very Light,DAB3B8
1021,Peony Light,D2999C
1022,Peony Medium Light,C96F69
1023,Peony,B84643
1024,Peony Medium,AD3328
1025,Peony Medium Dark,96090C
1026,Wineberry Very Light,DDC5C4
1027,Rose Wine Medium Dark,883246
1028,Raspberry Medium Dark,570625
1029,Antique Rose Ultra Dark,4D082E
1030,Thistle Medium Dark,4C3F86
1031,Antique Blue Ultra Light,B9CCD4
1032,Antique Blue Very Light,A4B8C3
1033,Antique Blue Light,8199AE
1034,Antique Blue Medium,47657C
1035,Antique Blue Dark,112339
1036,Antique Blue Very Dark,10233F
1037,Sea Blue Very Light,D1D3D5
1038,Glacier Blue Medium,779DC1
1039,Glacier Blue Medium Dark,36839C
1040,Pewter Medium,747976
1041,Stone Grey Very Dark,232D26
1042,Pine Very Light,588D30
1043,Grass Green Very Light,01370F
1044,Grass Green Ultra Dark,023510
1045,Toast Light,975724
1046,Toast,863C0F
1047,Cinnamon Light,C77133
1048,Cinnamon Medium,88320F
1049,Cinnamon,722009
1050,Tawny Medium Dark,000000
1060,Teal Ultra Light,8FB4AE
1062,Teal Very Light,6BA0A0
1064,Teal Light,4C8E89
1066,Teal Medium,166C61
1068,Teal,07514D
1070,Jade Light,85BAB6
1072,Jade Medium Light,54A39A
1074,Jade Medium,2A8F7B
1076,Jade,03685B
1080,Taupe Light,C1A578
1082,Taupe Medium Light,A78F60
1084,Taupe,846D45
1086,Taupe Dark,432C15
1088,Taupe Very Dark,2D180D
1089,Electric Blue Medium,0672BB
1090,Electric Blue Light,319AD4
1092,Sea Green Very Light,9FD1CE
1094,Beauty Rose Very Light,DA5F8A
1096,Slate Blue Light,90AEC2
1098,Crimson Red Light,B20818
4146,Flesh Medium Light,D2A08A
5975,Brick Dark,7C200F
8581,Stone Grey,707166
9046,Christmas Red,950414
9159,Glacier Blue,87ACCA
9575,Brick Medium Light,D27D63
''';

const madeiraCsv = r'''
code,name,color
0101,Off White,FFFCDF
0102,Golden Yellow Very Light,FFFAC1
0103,Lemon Light,FFF78F
0104,Lemon,FFE600
0105,Canary Bright,FFDD00
0106,Lemon Dark,FFCB04
0107,Canary Dark,FAA61A
0108,Topaz,FFCF30
0109,Topaz Light,FFDB74
0110,Topaz Very Light,FFED78
0111,Yellow Light Pale,FFEEBC
0112,Yellow Pale,FFE292
0113,Yellow Medium,FFCB04
0114,Tangerine Light,EB9123
0201,Tangerine Medium,F99D33
0202,Tangerine,F68B28
0203,Pumpkin,F5821F
0204,Pumpkin Light,F47920
0205,Burnt Orange,F26529
0206,Bright Orange,F04E23
0207,Burnt Orange Medium,F26522
0208,Burnt Orange Dark,DB4128
0209,Bright Orange Red,ED1C24
0210,Christmas Red Bright,C0272D
0211,Coral Red Very Dark,C4151C
0212,Coral Dark,D2342A
0213,Coral Medium,EF403D
0214,Coral,F26641
0301,Apricot Medium,F68D6F
0302,Apricot,F9AA8F
0303,Coral Light,E9948F
0304,Peach,FABFB7
0305,Peach Light,FCCFBF
0306,Peach Very Light,FEE6D3
0307,Orange Spice Light,F68C3C
0308,Orange Spice Medium,E98024
0309,Orange Spice Dark,D26E22
0310,Copper Light,CB572C
0311,Copper,DD5928
0312,Copper Medium,B00F16
0313,Red Copper,A82A1B
0314,Red Copper Dark,8B0204
0401,Terra Cotta Medium,9F3018
0402,Terra Cotta Medium,B86851
0403,Terra Cotta Light,E09A8B
0404,Salmon Light,F9B5B2
0405,Salmon,F58F92
0406,Salmon Medium,DC595C
0407,Salmon Very Dark,B0053A
0408,Carnation Very Light,F48FA6
0409,Melon Medium,F05B72
0410,Melon Dark,EF3F56
0411,Carnation Dark,ED1846
0412,Carnation Medium,EF3F60
0413,Carnation Light,F16781
0414,Rose Medium,F48FA6
0501,Baby Pink Light,FDDED7
0502,Salmon Very Light,FACACC
0503,Pink Medium,F8B6C1
0504,Rose Light,F3859B
0505,Cranberry Light,E67996
0506,Rose,E44D79
0507,Rose Dark,D11F5C
0508,Rose Very Dark,AD1D54
0509,Raspberry Very Dark,AE294C
0510,Christmas Red,C9243F
0511,Christmas Red Dark,9D0031
0512,Garnet,A70236
0513,Garnet Medium,8F0035
0514,Garnet Dark,71002A
0601,Garnet Very Dark,710024
0602,Mauve Dark,8C2E59
0603,Dusty Rose Ultra Dark,B10060
0604,Mauve,C83E80
0605,Mauve Medium,E57AA2
0606,Dusty Rose Very Light,F6A2B6
0607,Mauve Light,F9C0CE
0608,Dusty Rose Ultra Very Light,FBD4DA
0609,Dusty Rose Medium,F3859B
0610,Dusty Rose Dark,DB597E
0611,Geranium,F05A88
0612,Geranium Pale,F598B1
0613,Cranberry Very Light,F7ADC3
0614,Cranberry Light,F499B8
0701,Cyclamen Pink Light,F067A6
0702,Cyclamen Pink,EE3C96
0703,Cranberry Dark,C61669
0704,Cranberry Very Dark,C4006B
0705,Plum Dark,901B6B
0706,Plum Medium,A2238E
0707,Plum,B31E8E
0708,Plum Light,C63D96
0709,Plum Very Light,DB82B5
0710,Plum Ultra Light,E8A9CC
0711,Violet Light,B282BA
0712,Violet,7C51A1
0713,Lavender Ultra Dark,60489D
0714,Violet Very Dark,4A1E6B
0801,Lavender Light,C7B2D6
0802,Lavender Medium,B09ACA
0803,Lavender Dark,9D7EB9
0804,Lavender Very Dark,74569E
0805,Violet Very Dark,67676A
0806,Antique Violet Medium,80646E
0807,Antique Violet Light,C9B1C4
0808,Antique Mauve Very Light,EFEFCF
0809,Antique Mauve Medium,B6798E
0810,Antique Mauve Very Dark,834249
0811,Shell Pink Very Dark,6F1D20
0812,Shell Pink Light,C06574
0813,Shell Pink Very Light,E88C92
0814,Shell Pink Ultra Very Light,FCD4D1
0901,Blue Violet Light,ADC5E7
0902,Blue Violet Medium,6E84C2
0903,Blue Violet Very Dark,304694
0904,Cornflower Blue Very Dark,004688
0905,Cornflower Blue Dark,0061AA
0906,Cornflower Blue Medium,3D88BF
0907,Cornflower Blue Light,7AAFDE
0908,Delft Blue Pale,94CCDC
0909,Delft Blue,93BEE5
0910,Delft Blue Medium,5C9ACD
0911,Delft Blue Dark,0C7EBA
0912,Royal Blue,005DA3
0913,Royal Blue Dark,00519C
0914,Royal Blue Very Dark,034694
1001,Antique Blue Very Light,C9E9EA
1002,Blue Very Light,8BC2DA
1003,Baby Blue Medium,359BC8
1004,Baby Blue Dark,007FB2
1005,Baby Blue Very Dark,00598E
1006,Navy Blue Medium,004071
1007,Navy Blue,00224F
1008,Navy Blue Dark,001A4B
1009,Navy Blue Very Dark,000037
1010,Blue Very Dark,005EA1
1011,Blue Dark,0068A9
1012,Blue Medium,0084B8
1013,Blue Light,7CB0C4
1014,Blue Ultra Very Light,BCD9DE
1101,Turquoise Very Light,AFDEDC
1102,Electric Blue Dark,007DC6
1103,Electric Blue Medium,0095DA
1104,Sky Blue Very Light,BBE4E9
1105,Sky Blue,79BDD6
1106,Wedgewood Light,008FAB
1107,Wedgewood Dark,00719B
1108,Turquoise Dark,0097AD
1109,Teal Green Light,00A2B1
1110,Turquoise,2AA5AA
1111,Turquoise Light,60BBB9
1112,Sea Green Light,A5D9C9
1113,Sea Green Medium,87D1D1
1114,Sea Green Dark,00AD8E
1201,Aquamarine Light,70C7AD
1202,Bright Green,00A787
1203,Aquamarine,008B72
1204,Aquamarine Dark,007569
1205,Jade Very Dark,005B44
1206,Jade Medium,007F49
1207,Jade Light,66C18D
1208,Jade Very Light,B2DDC9
1209,Baby Green Medium,AAC5A7
1210,Nile Green Light,B3DDC0
1211,Nile Green,7FCAA5
1212,Nile Green Medium,53BD8D
1213,Emerald Green Light,18A56F
1214,Emerald Green Medium,009A4E
1301,Emerald Green Dark,00A65D
1302,Emerald Green Very Dark,009057
1303,Christmas Green,006F49
1304,Christmas Green Bright,008A56
1305,Christmas Green Light,0E8347
1306,Kelly Green,26A456
1307,Chartreuse,4CB857
1308,Chartreuse Bright,799D4E
1309,Pistachio Green Very Light,E5F0D4
1310,Pistachio Green Light,73A471
1311,Pistachio Green Medium,568455
1312,Pistachio Green Dark,286C49
1313,Pistachio Green Very Dark,166643
1314,Pistachio Green Ultra Dark,005335
1401,Forest Green,8BAA70
1402,Forest Green Medium,5F915E
1403,Forest Green Dark,417547
1404,Forest Green Very Dark,00613B
1405,Hunter Green Very Dark,005834
1406,Hunter Green Dark,286C49
1407,Hunter Green,2A724D
1408,Yellow Green Medium,61914F
1409,Yellow Green Light,B7C894
1410,Parrot Green Light,8FB03E
1411,Parrot Green Medium,629044
1412,Parrot Green Dark,4A8044
1413,Parrot Green Very Dark,157248
1414,Avocado Green Ultra Light,D1D885
1501,Avocado Green Very Light,A5B05C
1502,Avocado Green Light,79965D
1503,Avocado Green,638B4E
1504,Avocado Green Medium,507442
1505,Avocado Green Dark,2F3929
1506,Black Avocado Green,273123
1507,Avocado Green Very Dark,4C5F39
1508,Green Gray Dark,4C5F39
1509,Green Gray Medium,8D9578
1510,Green Gray,8C9C7B
1511,Fern Green Very Light,B3C7BE
1512,Fern Green Light,89A48C
1513,Fern Green,779079
1514,Fern Green Dark,005335
1601,Pine Green Dark,005B3C
1602,Pine Green Medium,466A50
1603,Pine Green,A1B982
1604,Yellow Green Very Light,C3DFA4
1605,Khaki Green Light,A5A159
1606,Khaki Green Medium,93853B
1607,Khaki Green Dark,756434
1608,Moss Green Dark,5F7044
1609,Moss Green,7D883F
1610,Olive Green Light,BCAE32
1611,Olive Green Medium,92943C
1612,Olive Green,7F7B3D
1613,Olive Green Dark,6E7134
1614,Olive Green Very Dark,6D653D
1701,Blue Green Light,B4CAB7
1702,Blue Green Medium,86AC9F
1703,Blue Green,418177
1704,Blue Green Dark,237266
1705,Blue Green Very Dark,0E4A44
1706,Gray Green Very Dark,0A5A6A
1707,Gray Green Medium,5B8690
1708,Gray Green Light,B2CBC8
1709,Gray Green Very Light,C9D8DC
1710,Antique Blue Light,77A8C4
1711,Antique Blue Medium,1A83A3
1712,Antique Blue Dark,046989
1713,Pewter Gray Very Dark,403639
1714,Pewter Gray,666C78
1801,Steel Gray Dark,797D89
1802,Steel Gray Light,9499A2
1803,Shell Gray Light,B5A9A6
1804,Pearl Gray Very Light,E2DDDA
1805,Beaver Gray Very Light,CBD3C9
1806,Shell Gray Medium,CBBABB
1807,Shell Gray Medium,B5A9A6
1808,Shell Gray Dark,8C8787
1809,Ash Gray Very Light,4C5050
1810,Beaver Brown Ultra Dark,383240
1811,Beaver Gray Very Dark,606559
1812,Beaver Gray Dark,7B7C71
1813,Beaver Gray Medium,8D8E82
1814,Beaver Gray Light,CBCBC4
1901,Brown Gray Very Light,D8D8C9
1902,Brown Gray Light,B6B19B
1903,Beige Gray Dark,8F7F70
1904,Brown Gray Very Dark,4A423F
1905,Beige Gray Ultra Dark,88775B
1906,Mocha Brown Light,B79881
1907,Beige Gray Medium,E3C9AF
1908,Beige Gray Light,EFE0D3
1909,Beige Brown Ultra Very Light,EFCDAF
1910,Beige Brown Very Light,E2B597
1911,Beige Brown Light,B8886E
1912,Beige Brown Medium,906650
1913,Beige Brown Dark,724238
1914,Beige Brown Very Dark,603438
2001,Mocha Brown Very Light,E3DBC9
2002,Mocha Brown Medium,8F7F70
2003,Mocha Brown Very Dark,5E423A
2004,Black Brown,2A0B0C
2005,Coffee Brown Ultra Dark,5F2629
2006,Coffee Brown Very Dark,44231A
2007,Coffee Brown Dark,724238
2008,Brown Medium,7B4529
2009,Brown Light,A75534
2010,Brown Very Light,CD7B3A
2011,Tan,CE8B4D
2012,Tan Light,E4B365
2013,Tan Very Light,EFC189
2014,Tan Ultra Very Light,FFE4B8
2101,Cream,FFFDE8
2102,Hazelnut Brown Light,CEAE87
2103,Yellow Beige Dark,B98750
2104,Hazelnut Brown Dark,A77436
2105,Hazelnut Brown Very Dark,82613A
2106,Drab Brown Dark,70513A
2107,Drab Brown,816951
2108,Drab Brown Light,A58B63
2109,Drab Brown Very Light,CEB78A
2110,Mustard Light,B8A779
2111,Mustard,9B8856
2112,Mustard Medium,816F46
2113,Golden Olive Very Dark,765833
2114,Golden Olive Dark,6F5F3C
2201,Golden Olive Medium,8A763B
2202,Golden Olive,A78237
2203,Golden Olive Light,D0A452
2204,Golden Olive Very Light,D0AD68
2205,Yellow Beige Light,F2E8BC
2206,Yellow Beige Medium,DAC38D
2207,Old Gold Very Light,F2DC92
2208,Old Gold Light,DBB969
2209,Old Gold Medium,DAA750
2210,Old Gold Very Dark,BB8632
2211,Topaz Medium,CE832D
2212,Topaz Dark,C4812F
2213,Topaz Very Dark,B16F33
2214,Topaz Ultra Very Dark,A76535
2301,Golden Brown Light,FAA74B
2302,Golden Brown Medium,DF7527
2303,Golden Brown Dark,954235
2304,Mahogany Very Dark,853135
2305,Mahogany Dark,A74232
2306,Mahogany Medium,B95730
2307,Mahogany Very Light,FAA85E
2308,Tawny Light,FFE5CA
2309,Desert Sand Light,E2B69F
2310,Rosewood Light,CB7C6E
2311,Desert Sand Ultra Very Dark,8D5340
2312,Desert Sand Very Dark,CC8D7B
2313,Tawny,FAB493
2314,Tawny Very Light,FFE4CA
2400,Black,001423
2401,Snow White,FFFFFF
2402,Winter White,FFFEF2
2403,Winter White,FFFDE8
2404,Ecru,FFEACD
2501,Garnet Very Dark,712B2F
2502,Terra Cotta Very Dark,A71C20
2503,Apricot Light,FABEAF
2504,Baby Blue Ultra Very Light,EFF8F1
2505,Apricot Light,005883
2506,Peacock Blue Very Dark,007093
2507,Turquoise Ultra Very Dark,005A6C
2508,Gray Green Dark,3C7C87
2509,Straw Dark,FDB813
2510,Straw,E8C31E
2511,Straw Light,FFF2BE
2512,Yellow Ultra Pale,FFE9BA
2513,Golden Brown Pale,FCAF17
2514,Straw Very Dark,EB9123
2601,Rosewood Light,A4756A
2602,Golden Brown Dark,682900
2603,Pine Green Dark,4C5F39
2604,Celadon Green Light,9EC898
2605,Terra Cotta Ultra Very Light,FBBEA7
2606,Garnet Dark,6D0304
2607,Winter White,55002A
2608,Mauve Dark,5D0047
2609,Mauve Medium,86005E
2610,Antique Mauve Light,DFA5AD
2611,Antique Violet Very Light,D6B4B6
2612,Antique Violet Light,B49AAC
2613,Antique Violet Dark,8E738E
2614,Antique Violet Dark,5A264B
2701,Navy Blue Dark,00143F
2702,Cornflower Blue,456AA5
2703,Moss Green Light,D5D53F
2704,Emerald Green Ultra Very Dark,00652E
2705,Aquamarine Dark,007B7E
2706,Sea Green Very Dark,00A88E
2707,Geranium Pale,F386A7
2708,Carnation Dark,ED145A
2709,Violet Very Dark,3D2680
2710,Lavender Ultra Dark,5A4084
2711,Lavender Medium,9A95C9
2712,Lavender Light,F9CBDF
2713,Plum Very Light,DB93C0
2714,Violet Very Dark,7E3F98
''';
