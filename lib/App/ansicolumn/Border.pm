package App::ansicolumn::Border;

=encoding utf-8

=head1 NAME

App::ansicolumn::Border - App::ansicolumn Border module

=head1 DESCRIPTION

Each item has five elements; C<right>, C<center>, C<left>, C<top>,
C<bottom>.

C<top> and C<bottom> items have single string.

C<right>, C<left> and C<center> items can hold string value or list
reference, and string value is equivalent to a list of single item.
If the list has single item, it is used on all positions.  If the
second item exists, it is used on middle position.  Third item is for
bottom position.

Class method C<add_style> can be used to add new border style.

This is experimental implementation and subject to change.

=cut

use v5.14;
use warnings;
use utf8;
use Data::Dumper;
use Text::ANSI::Fold::Util qw(ansi_width);

my %template = (
    __DEFAULT__ => 'space',
    space => {
	top    => '',
	left   => '',
	center => '  ',
	right  => '',
	bottom => '',
    },
    none => {
	top    => '',
	left   => '',
	center => '',
	right  => '',
	bottom => '',
    },
    side  => { right => ' ' , left => ' ' },
    left  => { right => ''  , left => '  ' },
    line => {
	center => "│ ", # "\x{2502} "
    },
    fat_line => {
	center => [ "█ ", "░ " ], # "\x{2588} "
    },
    vbar => {
	center => [ "╷ "  , # "\x{2577} "
		    "│ "  , # "\x{2502} "
		    "╵ " ], # "\x{2575} "
    },
    thick_vbar => {
	center => [ "▗ "  , # "\x{2597} "
		    "▐ "  , # "\x{2590} "
		    "▝ " ], # "\x{259D} "
    },
    fat_vbar => {
	center => [ "▄ "  , # "\x{2584} "
		    "█ "  , # "\x{2588} "
		    "▀ " ], # "\x{2580} "
    },
    hline => {
	top    => "─",
	center => " ",
	bottom => "─",
    },
    bottom_line => {
	center => " ",
	bottom => "─",
    },
    stick => {
	center => [ "╻ "  , # "\x{2577} "
		    "│ "  , # "\x{2502} "
		    "╹ " ], # "\x{2575} "
    },
    ascii_frame => {
	top    => "-",
	left   => [   "+" ,   "|" ],
	center => [ "+ +" , "| |" ],
	right  => [ "+"   , "|"   ],
	bottom => "-",
    },
    ascii_box => {
	top    =>   "-",
	left   => [ "+" , "|" ],
	center => [ "+" , "|" ],
	right  => [ "+" , "|" ],
	bottom =>   "-",
    },
    c_box => {
	top          =>   '*',
	left         => [ '/**',
			  '/* ' ],
	center       => [ '**/ /**',
			  ' */ /* ' ],
	right        => [ '**/',
			  ' */' ],
	bottom       =>   '*',
    },
    c_box2 => {
	top          =>   '*',
	left         => [ '/**',
			  ' * ',
			  ' **' ],
	center       => [ '** /**',
			  ' *  * ',
			  '**/ **' ],
	right        => [ '** ',
			  ' * ',
			  '**/' ],
	bottom       =>   '*',
    },
    box => {
	top    =>     "─",
	left   => [  "┌─"  ,
		     "│ "  ,
		     "└─" ],
	center => [ "┐┌─"  ,
		    "││ "  ,
		    "┘└─" ],
	right  => [ "┐"    ,
		    "│"    ,
		    "┘"   ],
	bottom =>     "─",
    },
    dash_box => {
	top    =>     "╴",
	left   => [  "╷╴"  ,
		     "╷ "  ,
		     "╶╶" ],
	center => [ "╴╷╴"  ,
		    "╵╷ "  ,
		    "╵╶╶" ],
	right  => [ "╴"    ,
		    "╵"    ,
		    "╵"   ],
	bottom =>   "╶",
    },
    round_box => {
	top    =>     "─",
	left   => [  "╭─"  ,
		     "│ "  ,
		     "╰─" ],
	center => [ "╮╭─"  ,
		    "││ "  ,
		    "╯╰─" ],
	right  => [ "╮"    ,
		    "│"    ,
		    "╯"   ],
	bottom =>     "─",
    },
    inner_box => {
	top    =>   "▄",
	left   => [ "▗" ,
		    "▐" ,
		    "▝" ],
	center => [ "▖▗" ,
		    "▌▐" ,
		    "▘▝" ],
	right  => [ "▖"  ,
		    "▌"  ,
		    "▘" ],
	bottom =>   "▀",
    },
    outer_box => {
	top    =>   "▀",
	left   => [ "▛"  ,
		    "▌"  ,
		    "▙" ],
	center => [ "▜▛" ,
		    "▐▌" ,
		    "▟▙" ],
	right  => [ "▜" ,
		    "▐" ,
		    "▟" ],
	bottom =>   "▄",
    },
    ladder => {
	top    =>    "─",
	bottom =>    "─",
	left   => [ ""  ,
		    ""  ,
		    "" ],
	center => [ "┬─"  ,
		    "│ "  ,
		    "┴─" ],
	right  => [ ""   ,
		    ""   ,
		    ""  ],
    },
    frame => {
	top    =>    "─",
	bottom =>    "─",
	left   => [ "┌─"  ,
		    "│ "  ,
		    "└─" ],
	center => [ "┬─"  ,
		    "│ "  ,
		    "┴─" ],
	right  => [ "┐"   ,
		    "│"   ,
		    "┘"  ],
    },
    dash_frame => {
	top    =>     "╴",
	left   => [  "╷╴"  ,
		     "╷ "  ,
		     "╶╶" ],
	center => [  "╴╴"  ,
		     "╵ "  ,
		     "└╶" ],
	right  => [ "╴"    ,
		    "╵"    ,
		    "╵"   ],
	bottom =>   "╶",
    },
    page_frame => {
	top    =>    "─",
	left   => [ "┌─"  ,
		    "│ "  ,
		    "└─" ],
	center => [ "──"  ,
		    "  "  ,
		    "──" ],
	right  => [ "┐"   ,
		    "│"   ,
		    "┘"  ],
	bottom =>    "─",
    },
    thin_shadow => {
	top    =>   "",
	left   => [ " "  ,
		    " "  ,
		    "▝" ],
	center => [ " ▖ " ,
		    " ▌ " ,
		    "▀▘▝" ],
	right  => [ " ▖" ,
		    " ▌" ,
		    "▀▘" ],
	bottom =>   "▀",
    },
    shadow => {
	top    =>   "",
	left   => [ " "  ,
		    " "  ,
		    " " ],
	center => [ " ▄ " ,
		    " █ " ,
		    "▀▀ " ],
	right  => [ " ▄" ,
		    " █" ,
		    "▀▀" ],
	bottom =>   "▀",
    },
    thin_shadow_box => {
	top    =>   "─",
	left   => [ "┌─"  ,
		    "│ "  ,
		    "└▄" ],
	center => [ "─┐ ┌─"  ,
		    " ▐ │ "  ,
		    "▄▟ └▄" ],
	right  => [ "─┐" ,
		    " ▐" ,
		    "▄▟" ],
	bottom =>   "▄",
    },
    shadow_box => {
	top    =>   "─",
	left   => [ "┌─"  ,
		    "│ "  ,
		    "└▄" ],
	center => [ "─┐ ┌─"  ,
		    " ▐▌│ "  ,
		    "▄▟▌└▄" ],
	right  => [ "─┐ " ,
		    " ▐▌" ,
		    "▄▟▌" ],
	bottom =>   "▄",
    },
    fat_box => {
	top    =>   "▀",
	left   => [ "█▀"  ,
		    "█ "  ,
		    "█▄" ],
	center => [ "▀█ █▀"  ,
		    " █ █ "  ,
		    "▄█ █▄" ],
	right  => [ "▀█" ,
		    " █" ,
		    "▄█" ],
	bottom =>   "▄",
    },
    very_fat_box => {
	top    =>   "█",
	left   => [ "███"  ,
		    "██ "  ,
		    "███" ],
	center => [ "███  ███"  ,
		    " ██  ██ "  ,
		    "███  ███" ],
	right  => [ "███" ,
		    " ██" ,
		    "███" ],
	bottom =>   "█",
    },
    fat_frame => {
	top    =>   "▀",
	left   => [ "█▀"  ,
		    "█ "  ,
		    "█▄" ],
	center => [ "▀█▀"  ,
		    " █ "  ,
		    "▄█▄" ],
	right  => [ "▀█" ,
		    " █" ,
		    "▄█" ],
	bottom =>   "▄",
    },
    very_fat_frame => {
	top    =>   "█",
	left   => [ "███"  ,
		    "██ "  ,
		    "███" ],
	center => [ "████"  ,
		    " ██ "  ,
		    "████" ],
	right  => [ "███" ,
		    " ██" ,
		    "███" ],
	bottom =>   "█",
    },
    fat_dash_box => {
	top    => "▘",
	left   => [ "▘", "▘", "▚" ],
	center => [ "▚ ▘", "▗ ▘", "▗ ▚" ],
	right  => [ "▚", "▗", "▗" ],
	bottom => "▗",
    },
    fat_dash_frame => {
	top    => "▘",
	left   => [ "▘", "▘", "▚" ],
	center => [ "▚▘", "▗ ", "▗▗" ],
	right  => [ "▚", "▗", "▗" ],
	bottom => "▗",
    },
    zebra_frame => {
	top    => "▘",
	left   => [ "▘", "▘", "▚" ],
	center => [ "▚▘", "▗▘", "▗▚" ],
	right  => [ "▚", "▗", "▗" ],
	bottom => "▗",
    },
    checker_box => {
	top    => "▘",
	left   => [ "▚▘", "▚ ", "▚▗" ],
	center => [ "▚ ▚▘", "▚ ▚ ", "▚ ▚▗" ],
	right  => "▚",
	bottom => "▗",
    },
    checker_frame => {
	top    => "▘",
	left   => [ "▚▘", "▚ ", "▚▗" ],
	center => [ "▚▘", "▚ ", "▚▗" ],
	right  => "▚",
	bottom => "▗",
    },
    comb => {
	top    =>    "─",
	left   => [ "┌─"  ,
		    "│ "  ,
		    "│ " ],
	center => [ "┬─"  ,
		    "│ "  ,
		    "│ " ],
	right  => [ "┐"   ,
		    "│"   ,
		    "│"  ],
    },
    rake => {
	left   => [ "│ "  ,
		    "│ "  ,
		    "└─" ],
	center => [ "│ "  ,
		    "│ "  ,
		    "┴─" ],
	right  => [ "│"   ,
		    "│"   ,
		    "┘"  ],
	bottom =>    "─",
    },
    mesh => {
	left   => [ "│"  ,
		    "│"  ,
		    "├" ],
	center => [ "│"  ,
		    "│"  ,
		    "┼" ],
	right  => [ "│"  ,
		    "│"  ,
		    "┤" ],
	bottom =>   "─",
    },
    hsem => {
	top    =>   "─",
	left   => [ "├"  ,
		    "│"  ,
		    "│" ],
	center => [ "┼"  ,
		    "│"  ,
		    "│" ],
	right  => [ "┤"  ,
		    "│"  ,
		    "│" ],
    },
    dumbbell => {
	center => [ "▄ "  , # "\x{2584} "
		    "│ "  , # "\x{2502} "
		    "▀ " ], # "\x{2580} "
    },
    ribbon => {
	center => [ "┌┐ "  , # "\x{250c}\x{2510}"
		    "││ "  , # "\x{2502}\x{2502}"
		    "└┘ " ], # "\x{2514}\x{2518}"
	left => ' ',
    },
    round_ribbon => {
	center => [ "╭╮ "  , # "\x{256D}\x{256E}"
		    "││ "  , # "\x{2502}\x{2502}"
		    "╰╯ " ], # "\x{2570}\x{256F}"
    },
    double_ribbon => {
	center => [ "╔╗ "  , # "\x{2554}\x{2557}"
		    "║║ "  , # "\x{2551}\x{2551}"
		    "╚╝ " ], # "\x{255A}\x{255D}"
    },
    corner => {
	top    => " ",
	left   => [ "◲", " ", "◳" ],
	center => [ "◱ ◲", "   ", "◰ ◳" ],
	right  => [ "◱", " ", "◰" ],
	bottom => " ",
    },
    crop => {
	top    => " ",
	left   => [ "⌏", " ", "⌍" ],
	center => [ "⌎ ⌏", "   ", "⌌ ⌍" ],
	right  => [ "⌎", " " , "⌌" ],
	bottom => " ",
    },
    bracket => {
	top    => "",
	left   => [ "┌ ", "│ ", "└ " ],
	center => [ " ┐ ┌ ", " │ │ ", " ┘ └ " ],
	right  => [ " ┐", " │" , " ┘" ],
	bottom => "",
    },
    side_bracket => {
	top    => "",
	left   => [ "┌ ", "│ ", "└ " ],
	center => [ " ╷ ", " │ ", " ╵ " ],
	right  => [ " ┐", " │" , " ┘" ],
	bottom => "",
    },
    left_bracket => {
	top    => "",
	left   => [ "┌ ", "│ ", "└ " ],
	center  => [ "┌ ", "│ ", "└ " ],
	bottom => "",
    },
    right_bracket => {
	top    => "",
	center => [ " ┐ ", " │ " , " ┘ " ],
	right  => [ " ┐", " │" , " ┘ " ],
	bottom => "",
    },
    paren => {
	top    => "",
	left   => [ "⎛ ", "⎜ ", "⎝ " ],
	center => [ " ⎞ ⎛ ", " ⎟ ⎜ ", " ⎠ ⎝ " ],
	right  => [ " ⎞", " ⎟" , " ⎠" ],
	bottom => "",
    },
    );

use Clone qw(clone);

for my $style (qw(line vbar hline bottom_line box dash_box shadow_box ladder frame dash_frame page_frame comb rake mesh bracket side_bracket left_bracket right_bracket
		  dumbbell ribbon)) {
    $template{$style} // next;
    my $new = $template{"heavy_$style"} = clone $template{$style};
    while (my($k, $v) = each %$new) {
	for (ref $v ? @$v : $new->{$k}) {
	    $_ = heavy($_);
	}
    }
}

sub heavy {
    $_[0] =~ tr[─│┌┐└┘├┤┬┴┼╴╵╶╷][━┃┏┓┗┛┣┫┳┻╋╸╹╺╻]r;
}

# handle alias styles
for my $style (keys %template) {
    while (not ref (my $alias = $template{$style})) {
	($template{$style} = $template{$alias}) // last;
    }
}

sub new {
    my $class = shift;
    my $style = @_ ? shift : '__DEFAULT__';
    (bless { %template, __INSET__ => [ 0, 0 ] }, $class)->style($style);
}

sub styles {
    my $obj = shift;
    grep { $_ !~ /^__/ } sort keys %$obj;
}

# STYLE:DRAW:BLANK draws the parts in DRAW, leaves the parts in BLANK
# blank, and closes up the others.  -DRAW names the parts not to draw.
# Return the name of the style, and DRAW and BLANK (DRAW is undefined
# without them).
sub _piece {
    my($obj, $s) = @_;
    my($draw, $blank);
    my($name, $rest) = split /:/, $s, 2;
    if (defined $rest) {
	($draw, $blank) = split /:/, $rest, 2;
	$draw //= '';		# STYLE:, where split gives nothing
	$blank //= '';
	my $minus = $draw =~ s/^-//;
	for ($draw, $blank) {
	    /^[tblrcnswe]*\z/ or die "$s: Unknown border part.\n";
	    tr[nswe][tblr];
	}
	$draw = join '', grep { index($draw, $_) < 0 } qw(t b l r c)
	    if $minus;
	# an empty DRAW draws the parts not in BLANK: STYLE:, STYLE:: and
	# STYLE are the same, and STYLE::c leaves only the center blank
	$draw = join '', grep { index($blank, $_) < 0 } qw(t b l r c)
	    if $draw eq '' and not $minus;
    }
    if ($name =~ /^random$/i) {
	my @styles = $obj->styles;
	$name = $styles[rand @styles];
    }
    ($name =~ tr[-][_]r, $draw, $blank);
}

sub style {
    my $obj = shift;
    return $obj->{__STYLE__} unless @_;
    my $s = shift;
    # STYLE+STYLE: the parts of the styles together (see _combine)
    my @pieces = map { [ $obj->_piece($_) ] } split /\+/, $s, -1;
    $obj->{$_->[0]} or return undef for @pieces;
    $obj->{__STYLE__} = $s =~ tr[-][_]r
	unless @pieces == 1 and $s =~ /^random(?::|$)/i;
    my $hash;
    if (@pieces > 1) {
	$hash = $obj->_combine(@pieces);
    } else {
	my($style, $draw, $blank) = @{$pieces[0]};
	undef $draw if defined $draw
	    and 5 == grep { index($draw, $_) >= 0 } qw(t b l r c);
	$hash = defined $draw
	    ? _parts($obj->{$style}, $draw, $blank) : $obj->{$style};
    }
    # the lines alone: a part which the style does not have is of space
    $obj->{__LINES__} = {
	map { $_ => $hash->{$_} // $obj->{space}{$_} } qw(top bottom left center right)
    };
    $obj->_set_inset;
}

# The margin between the lines and the text, on the left and the right
# of the text.  It is not a part of the style, and is there for a part
# closed up, too.
sub inset {
    my $obj = shift;
    return @{$obj->{__INSET__}} unless @_;
    $obj->{__INSET__} = [ @_[0, 1] ];
    $obj->_set_inset;
}

# Make the strings of the border from the lines and the inset.  The
# margin is the top (bottom) line on that row, and spaces on the others.
sub _set_inset {
    my $obj = shift;
    my $lines = $obj->{__LINES__};
    my($l, $r) = @{$obj->{__INSET__}};
    my @fill = map { length ? $_ : " " } $lines->{top}, " ", $lines->{bottom};
    my %margin = (left => [ 0, $l ], center => [ $r, $l ], right => [ $r, 0 ]);
    my %new = map { $_ => $lines->{$_} } qw(top bottom);
    for my $place (keys %margin) {
	my($before, $after) = @{$margin{$place}};
	my $add = sub {
	    my @r = ref $_[0] ? @{$_[0]} : $_[0];
	    [ map { $fill[$_] x $before . $r[$_ % @r] . $fill[$_] x $after } 0 .. 2 ];
	};
	my $e = $lines->{$place};
	$new{$place} = ref $e && ref $e->[0]	# a list for each page
	    ? [ map { $add->($_) } @$e ] : $add->($e);
    }
    $obj->{__CURRENT__} = \%new;
    $obj;
}

#
# Make a style of %$style which draws the parts in $draw (t, b, l, r,
# c: top, bottom, left, right, center), leaves the parts in $blank
# blank, and closes up the others.  A blank top or bottom is a line of
# spaces, where labels are shown.  A blank left, right or center
# keeps its width: the top or bottom line on those rows, and spaces on
# the middle rows.  A closed up one is removed, and the panes get its
# columns.
#
# STYLE+STYLE: each part is taken from the last style which draws it
# or leaves it blank (all the parts, for a style without them), and the
# parts named by none are closed up.  An edge or the center of a style
# without the top (bottom) line is a line through the top (bottom) row,
# as the line of another style may be there.
sub _combine {
    my $obj = shift;
    my %key = (t => 'top', b => 'bottom', l => 'left', r => 'right', c => 'center');
    my(%src, %how);
    for (@_) {
	my($name, $draw, $blank) = @$_;
	$draw //= 'tblrc';
	$blank //= '';
	for my $p (qw(t b l r c)) {
	    my $how = index($draw, $p) >= 0 ? 'draw'
		: index($blank, $p) >= 0 ? 'blank' : next;
	    $src{$p} = $name;
	    $how{$p} = $how;
	}
    }
    my $line = sub { defined $_[0] && $_[0] ne '' };
    my $through = sub {
	my($e, $top, $bottom) = @_;
	my @r = ref $e ? @$e : ($e);
	my @x = map { $r[$_ % @r] } 0 .. 2;	# as get_by_style
	$x[0] = $x[1] unless $top;
	$x[2] = $x[1] unless $bottom;
	\@x;
    };
    my %base;
    for my $p (qw(t b l r c)) {
	my $key = $key{$p};
	my $style = defined $src{$p} ? $obj->{$src{$p}} : do {
	    $base{$key} = '';
	    next;
	};
	my $e = $style->{$key};
	if ($p =~ /[lrc]/ and defined $e) {
	    my @line = map { $line->($style->{$_}) } qw(top bottom);
	    $e = ref $e && ref $e->[0]	# a list for each page
		? [ map { $through->($_, @line) } @$e ]
		: $through->($e, @line);
	}
	$base{$key} = $e if defined $e;
    }
    my($draw, $blank) = map {
	my $h = $_;
	join '', grep { ($how{$_} // '') eq $h } qw(t b l r c);
    } qw(draw blank);
    _parts(\%base, $draw, $blank);
}

sub _parts {
    my($style, $draw, $blank) = @_;
    my %how = map {
	$_ => index($draw, $_) >= 0 ? 'draw' : index($blank, $_) >= 0 ? 'blank' : 'close'
    } qw(t b l r c);
    my $new = clone $style;
    $new->{$_} //= '' for qw(top bottom);
    my $fill = sub {
	my($f, $w) = @_;
	return ' ' x $w if $f eq '';
	my $s = $f x $w;
	$s = substr($s, 0, length($s) - 1) while ansi_width($s) > $w;
	$s . ' ' x ($w - ansi_width($s));
    };
    # top, middle and bottom rows of one list of an entry
    my $rows = sub {
	my $e = shift;
	my @r = ref $e ? @$e : ($e);
	[ map { $r[$_ % @r] } 0 .. 2 ];	# as get_by_style
    };
    my $convert = sub {
	my($e, $how) = @_;
	return [ ('') x 3 ] if $how eq 'close';
	my $r = $rows->($e);
	if ($how eq 'blank') {
	    my $line = sub { $how{$_[0]} eq 'draw' ? $new->{$_[1]} : '' };
	    $r->[0] = $fill->($line->(t => 'top'),    ansi_width($r->[0]));
	    $r->[1] = ' ' x ansi_width($r->[1]);
	    $r->[2] = $fill->($line->(b => 'bottom'), ansi_width($r->[2]));
	}
	$r->[0] = $r->[1] if $how{t} ne 'draw';
	$r->[2] = $r->[1] if $how{b} ne 'draw';
	$r;
    };
    for my $place (qw(left right center)) {
	my $e = $new->{$place} // next;
	my $how = $how{substr $place, 0, 1};
	$new->{$place} = ref $e && ref $e->[0]	# a list for each page
	    ? [ map { $convert->($_, $how) } @$e ]
	    : $convert->($e, $how);
    }
    for ([ t => 'top' ], [ b => 'bottom' ]) {
	my($letter, $key) = @$_;
	$new->{$key} = { draw => $new->{$key}, blank => ' ', close => '' }->{$how{$letter}};
    }
    $new;
}

sub get {
    my $obj = shift;
    $obj->get_by_style('__CURRENT__', @_) // $obj->get_by_style('__DEFAULT__', @_)
	// die;
}

# The sizes of the parts: the lines of the top and the bottom (0 or
# 1), and the columns of the lines of the left, the center and the
# right.  The inset is apart from them.
sub geometry {
    my $obj = shift;
    my $width = sub { length $obj->get_by_style("__LINES__", @_) };
    (
     (map { $_ => $width->($_) > 0 ? 1 : 0 } qw(top bottom)),
     (map { $_ => $width->($_) } qw(left center right)),
     inset => join(",", $obj->inset),
    );
}

sub add_style {
    my $obj = shift;
    die if @_ % 2;
    while (my($name, $style) = splice @_, 0, 2) {
	$template{$name} = $style;
    }
    $obj;
}

sub get_by_style ($ $$;$$) {
    my $obj = shift;
    my($style, $place, $position, $page) = (shift, shift, shift//0, shift//0);
    my $hash = $obj->{$style} // return undef;
    my $entry = $hash->{$place} // return undef;
    if (not ref $entry) {
	return $entry;
    } elsif (@$entry == 0) {
	return undef;
    } else {
	my $target = ref $entry->[0] ? $entry->[$page / @$entry] : $entry;
	return $target->[$position % @$target];
    }
}

1;
