use v5.14;
use warnings;
use utf8;
use Test::More 0.98;
use File::Spec;
use open IO => ':utf8', ':std';

use lib './t';
use ac;
use App::ansicolumn::Border;

# do not read the rc file of the user
$ENV{HOME} = File::Spec->rel2abs('t/home');

# --inset=L,R: the margin between the lines of the border and the
# text, which is not a part of the border style.

App::ansicolumn::Border->add_style(
    t_lines => { top => '-', left => '|', center => '|', right => '|', bottom => '=' },
    t_pages => { top => '-', center => [ [ 'a' ], [ 'b' ] ], bottom => '-' },
    t_open  => { left => '|', center => '|', right => '|' },
);

{
    my $b = App::ansicolumn::Border->new('t_lines')->inset(1, 1);
    is_deeply [ $b->inset ], [ 1, 1 ], 'inset tells the margin';
    is $b->get('left',   1), '| ',  'left: the line and the left margin';
    is $b->get('center', 1), ' | ', 'center: the right margin, the line and the left margin';
    is $b->get('right',  1), ' |',  'right: the right margin and the line';
    is $b->get('left',   0), '|-',  'the margin on the top row is the top line';
    is $b->get('center', 2), '=|=', 'the margin on the bottom row is the bottom line';

    $b->inset(2, 0);
    is $b->get('center', 1), '|  ', 'inset is changed, not added';
    is_deeply { $b->geometry },
	{ top => 1, bottom => 1, left => 1, center => 1, right => 1, inset => '2,0' },
	'geometry tells the lines and the inset apart';

    $b->style('t_lines:tb');
    is $b->get('left', 1), '  ', 'an edge closed up keeps the margin';
    is $b->get('left', 0), '--', 'and the top line goes through it';

    $b->style('t_open');
    is $b->get('left', 0), '|  ', 'without the top line the margin is spaces';
}

{
    my $b = App::ansicolumn::Border->new('t_pages')->inset(1, 0);
    is_deeply $b->{__CURRENT__}{center},
	[ [ 'a-', 'a ', 'a-' ], [ 'b-', 'b ', 'b-' ] ], 'a list for each page';
}

my $stdin = join '', map "$_\n", 1 .. 8;
sub col { ac->new(qw(-C2 -w40), @_)->exec($stdin) }
sub ask { ac->new(@_, '--ask-geometry')->exec('') }

like ask(qw(-DB -w80 -C2 --bs=box --inset=2)),   qr/ inset=2,2 /, '--inset=N is N,N';
like ask(qw(-DB -w80 -C2 --bs=box --inset=2,0)), qr/ inset=2,0 /, '--inset=L,R';
like ask(qw(-D  -w80 -C2 --inset=2)), qr/ inset=0,0 width=80 panes=2 span=40$/,
    'no border, no inset';
is col('--inset=3'), col(), '--inset without the border changes nothing';

{
    my @l = split /\n/, col(qw(-P5 --bs=box --inset=2), '--label=NW= %n ');
    is length($l[0]), 40, 'the top line with a label keeps the width';
    like $l[0], qr/^┌─* 1 ─+┐┌─* 2 ─+┐$/, 'the labels on the top line';
    is length($l[1]), 40, 'the width of a line';
    like $l[1], qr/^│   1 .*  ││   4 .*  │$/, 'the margin on both sides';
}

for my $bad (qw(-1 a 1,2,3 1, ,1)) {
    my $out = qx{"$^X" -Ilib script/ansicolumn --border --inset=$bad /dev/null 2>&1};
    isnt $? >> 8, 0, "--inset=$bad fails";
    like $out, qr/^\Q$bad\E: Invalid inset\.$/m, "--inset=$bad message";
}

done_testing;
