#!/usr/bin/perl

#------------------------------------------------------------------------
#    Copyright (C) 2011 Luca Amore <luca.amore at gmail.com>
#
#    plfract is free software: you can redistribute it and/or modify
#    it under the terms of the GNU General Public License as published by
#    the Free Software Foundation, either version 3 of the License, or
#    (at your option) any later version.
#
#    plfract is distributed in the hope that it will be useful,
#    but WITHOUT ANY WARRANTY; without even the implied warranty of
#    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
#    GNU General Public License for more details.
#
#    You should have received a copy of the GNU General Public License
#    along with plfract.  If not, see <http://www.gnu.org/licenses/>.
#------------------------------------------------------------------------

use strict;
use warnings;
use Getopt::Long;
use List::Util qw(min max);

# Constants
my $ESCAPE_RADIUS_SQUARED = 4;  # Escape radius squared (|z|^2 < 4)
my $ROUNDING_FACTOR = 0.5;      # Rounding factor for intensity calculation

# Default values
my $ITERATIONS = 250;
my ($SIZEX, $SIZEY) = (140, 40);
my ($RE_MIN, $RE_MAX) = (-2.2, 2.2);
my ($IM_MIN, $IM_MAX) = (-1.0, 1.0);
my ($K_re, $K_im) = (-0.835, -0.2321);
my $output_file = '';
my $show_progress = 0;
my $preset_name = '';
my $fractal_type = 'julia';  # julia, mandelbrot, burningship, tricorn

# Default palette (ASCII characters from light to dark)
my @INTENSITIES = split //, q/ '`^",:;Il!i><~+_-?][}{1)(|\/tfjrxnuvczXYUJCLQ0OZmwqpdbkhao*#MW&8%B@$/;

# Available palettes
my %PALETTES = (
    'default' => q/ '`^",:;Il!i><~+_-?][}{1)(|\/tfjrxnuvczXYUJCLQ0OZmwqpdbkhao*#MW&8%B@$/,
    'simple' => q/ .*o&8#@/,
    'medium' => q/ .:-=+*#%@/,
    'detailed' => q/ .,:!,*oe&#%@/,
    'extended' => q/ .,:;+=oaeO$@A#M/,
);

# Julia set presets - famous constants K with descriptive names
# Format: name => { k_re => value, k_im => value, description => "text" }
my %JULIA_PRESETS = (
    'seahorse' => {
        k_re => -0.74543,
        k_im => 0.11301,
        description => 'Seahorse - intricate spiral patterns resembling seahorses'
    },
    'dragon' => {
        k_re => -0.123,
        k_im => 0.745,
        description => 'Dragon - dragon-like curved structures'
    },
    'rabbit' => {
        k_re => -0.123,
        k_im => 0.745,
        description => 'Douady\'s Rabbit - rabbit-shaped fractal structure'
    },
    'san-marco' => {
        k_re => -0.75,
        k_im => 0.11,
        description => 'San Marco - basilica-like architectural patterns'
    },
    'siegel-disk' => {
        k_re => -0.390541,
        k_im => -0.586788,
        description => 'Siegel Disk - circular disk-like structures'
    },
    'fatou-dust' => {
        k_re => -0.4,
        k_im => 0.6,
        description => 'Fatou\'s Dust - scattered dust-like patterns'
    },
    'dendrite' => {
        k_re => 0.0,
        k_im => 1.0,
        description => 'Dendrite - tree-like branching structures'
    },
    'basilica' => {
        k_re => -1.0,
        k_im => 0.0,
        description => 'Basilica - symmetric basilica-shaped structure'
    },
    'corona' => {
        k_re => -0.8,
        k_im => 0.156,
        description => 'Corona - crown-like circular patterns'
    },
    'cactus' => {
        k_re => -0.75,
        k_im => 0.11,
        description => 'Cactus - spiky cactus-like formations'
    },
    'default-j3' => {
        k_re => -0.835,
        k_im => -0.2321,
        description => 'Default j3.pl - original j3.pl constants'
    },
    'default-j4' => {
        k_re => -0.70176,
        k_im => -0.3842,
        description => 'Default j4.pl - original j4.pl constants'
    },
    'spiral' => {
        k_re => -0.618,
        k_im => 0.0,
        description => 'Spiral - golden ratio spiral patterns'
    },
    'flame' => {
        k_re => -0.7269,
        k_im => 0.1889,
        description => 'Flame - flame-like flickering patterns'
    },
    'snowflake' => {
        k_re => -0.5,
        k_im => 0.5,
        description => 'Snowflake - six-fold symmetric snowflake patterns'
    },
    'mandelbrot-center' => {
        k_re => 0.0,
        k_im => 0.0,
        description => 'Mandelbrot Center - corresponds to center of Mandelbrot set'
    },
);

# Command line options
GetOptions(
    'iterations=i' => \$ITERATIONS,
    'width=i' => \$SIZEX,
    'height=i' => \$SIZEY,
    're-min=f' => \$RE_MIN,
    're-max=f' => \$RE_MAX,
    'im-min=f' => \$IM_MIN,
    'im-max=f' => \$IM_MAX,
    'k-re=f' => \$K_re,
    'k-im=f' => \$K_im,
    'preset=s' => \$preset_name,
    'list-presets' => sub {
        list_presets();
        exit 0;
    },
    'fractal-type=s' => sub {
        my ($opt, $val) = @_;
        my %valid_types = map { $_ => 1 } qw(julia mandelbrot burningship tricorn);
        if (exists $valid_types{$val}) {
            $fractal_type = $val;
        } else {
            die "Unknown fractal type: $val\nAvailable types: " . join(', ', sort keys %valid_types) . "\n";
        }
    },
    'palette=s' => sub {
        my ($opt, $val) = @_;
        if (exists $PALETTES{$val}) {
            @INTENSITIES = split //, $PALETTES{$val};
        } else {
            die "Unknown palette: $val\nAvailable palettes: " . join(', ', keys %PALETTES) . "\n";
        }
    },
    'output=s' => \$output_file,
    'progress' => \$show_progress,
    'help' => sub {
        print_help();
        exit 0;
    },
) or die "Error in command line arguments\n";

# Apply preset if specified (only for Julia sets)
if ($preset_name) {
    if ($fractal_type ne 'julia') {
        die "Presets are only available for Julia sets. Use --fractal-type julia first.\n";
    }
    if (exists $JULIA_PRESETS{$preset_name}) {
        $K_re = $JULIA_PRESETS{$preset_name}->{k_re};
        $K_im = $JULIA_PRESETS{$preset_name}->{k_im};
        my $sign = $K_im >= 0 ? '+' : '';
        print STDERR "Using preset '$preset_name': K = $K_re $sign $K_im i\n";
        print STDERR "  " . $JULIA_PRESETS{$preset_name}->{description} . "\n";
    } else {
        die "Unknown preset: '$preset_name'\nUse --list-presets to see available presets.\n";
    }
}

# Adjust default ranges for Mandelbrot if using default values
if ($fractal_type eq 'mandelbrot') {
    # Better default range for Mandelbrot set (only if user didn't specify custom ranges)
    # Check if we're using the original default values
    if ($RE_MIN == -2.2 && $RE_MAX == 2.2) {
        ($RE_MIN, $RE_MAX) = (-2.5, 1.0);
    }
    if ($IM_MIN == -1.0 && $IM_MAX == 1.0) {
        # Already correct for Mandelbrot
    }
}

# Validate inputs
validate_inputs();

# Calculate step factors for coordinate mapping
my $re_factor = ($RE_MAX - $RE_MIN) / $SIZEX;
my $im_factor = ($IM_MAX - $IM_MIN) / $SIZEY;

# Calculate intensity step
my $INTENSITIES_STEP = $ITERATIONS / $#INTENSITIES;

# Open output file if specified
my $output_handle;
if ($output_file) {
    open($output_handle, '>', $output_file) or die "Cannot open output file '$output_file': $!\n";
    select $output_handle;
}

# Main rendering loop
# For each point C in the complex plane, iterate until escape or max iterations
my $C_im = $IM_MIN;

print STDERR "Rendering $fractal_type fractal...\n" if $show_progress;

for (my $yy = 0; $yy < $SIZEY; $yy++) {
    my $C_re = $RE_MIN;

    for (my $xx = 0; $xx < $SIZEX; $xx++) {
        # Calculate iterations for this point based on fractal type
        my $iterations;
        if ($fractal_type eq 'julia') {
            $iterations = calculate_julia_iterations($C_re, $C_im, $K_re, $K_im, $ITERATIONS);
        } elsif ($fractal_type eq 'mandelbrot') {
            $iterations = calculate_mandelbrot_iterations($C_re, $C_im, $ITERATIONS);
        } elsif ($fractal_type eq 'burningship') {
            $iterations = calculate_burningship_iterations($C_re, $C_im, $ITERATIONS);
        } elsif ($fractal_type eq 'tricorn') {
            $iterations = calculate_tricorn_iterations($C_re, $C_im, $ITERATIONS);
        }
        
        # Draw pixel based on iteration count
        print dot($iterations);

        $C_re += $re_factor;
    }

    print "\n";
    $C_im += $im_factor;

    # Show progress
    if ($show_progress && ($yy + 1) % 5 == 0) {
        my $percent = int(($yy + 1) / $SIZEY * 100);
        print STDERR "\rProgress: $percent% ($yy+1/$SIZEY rows)";
    }
}

if ($show_progress) {
    print STDERR "\rProgress: 100% ($SIZEY/$SIZEY rows) - Complete!\n";
}

# Restore STDOUT if we redirected
if ($output_file) {
    close($output_handle);
    select STDOUT;
    print "Output saved to '$output_file'\n";
}

#------------------------------------------------------------------------
# Subroutines
#------------------------------------------------------------------------

# Calculate Julia set iterations for a given point C
# Formula: Z0 = C, Zn+1 = Zn^2 + K
# Returns the number of iterations before escape (or max iterations if no escape)
sub calculate_julia_iterations {
    my ($C_re, $C_im, $K_re, $K_im, $max_iterations) = @_;
    
    my ($Z_re, $Z_im) = ($C_re, $C_im);
    my $i;
    
    for ($i = 1; $i < $max_iterations; $i++) {
        # Calculate |Z|^2 = Z_re^2 + Z_im^2
        my ($Z_re2, $Z_im2) = ($Z_re * $Z_re, $Z_im * $Z_im);
        
        # Check escape condition: |Z|^2 >= ESCAPE_RADIUS_SQUARED
        last unless ($Z_re2 + $Z_im2 < $ESCAPE_RADIUS_SQUARED);
        
        # Calculate next iteration: (a+bi)^2 = a^2 + 2abi - b^2
        # Zn+1 = Zn^2 + K
        $Z_im = 2 * $Z_re * $Z_im + $K_im;
        $Z_re = $Z_re2 - $Z_im2 + $K_re;
    }
    
    return $i;
}

# Calculate Mandelbrot set iterations for a given point C
# Formula: Z0 = 0, Zn+1 = Zn^2 + C
# Returns the number of iterations before escape (or max iterations if no escape)
sub calculate_mandelbrot_iterations {
    my ($C_re, $C_im, $max_iterations) = @_;
    
    my ($Z_re, $Z_im) = (0.0, 0.0);
    my $i;
    
    for ($i = 1; $i < $max_iterations; $i++) {
        # Calculate |Z|^2 = Z_re^2 + Z_im^2
        my ($Z_re2, $Z_im2) = ($Z_re * $Z_re, $Z_im * $Z_im);
        
        # Check escape condition: |Z|^2 >= ESCAPE_RADIUS_SQUARED
        last unless ($Z_re2 + $Z_im2 < $ESCAPE_RADIUS_SQUARED);
        
        # Calculate next iteration: (a+bi)^2 = a^2 + 2abi - b^2
        # Zn+1 = Zn^2 + C
        $Z_im = 2 * $Z_re * $Z_im + $C_im;
        $Z_re = $Z_re2 - $Z_im2 + $C_re;
    }
    
    return $i;
}

# Calculate Burning Ship fractal iterations for a given point C
# Formula: Z0 = 0, Zn+1 = (|Re(Zn)| + i|Im(Zn)|)^2 + C
# Returns the number of iterations before escape (or max iterations if no escape)
sub calculate_burningship_iterations {
    my ($C_re, $C_im, $max_iterations) = @_;
    
    my ($Z_re, $Z_im) = (0.0, 0.0);
    my $i;
    
    for ($i = 1; $i < $max_iterations; $i++) {
        # Take absolute values before squaring
        my $Z_re_abs = abs($Z_re);
        my $Z_im_abs = abs($Z_im);
        
        # Calculate |Z|^2 = Z_re^2 + Z_im^2
        my ($Z_re2, $Z_im2) = ($Z_re_abs * $Z_re_abs, $Z_im_abs * $Z_im_abs);
        
        # Check escape condition: |Z|^2 >= ESCAPE_RADIUS_SQUARED
        last unless ($Z_re2 + $Z_im2 < $ESCAPE_RADIUS_SQUARED);
        
        # Calculate next iteration: (|a| + i|b|)^2 = a^2 + 2i|a||b| - b^2
        # Zn+1 = (|Re(Zn)| + i|Im(Zn)|)^2 + C
        $Z_im = 2 * $Z_re_abs * $Z_im_abs + $C_im;
        $Z_re = $Z_re2 - $Z_im2 + $C_re;
    }
    
    return $i;
}

# Calculate Tricorn (Mandelbar) fractal iterations for a given point C
# Formula: Z0 = 0, Zn+1 = (conj(Zn))^2 + C = (Re(Zn) - i*Im(Zn))^2 + C
# Returns the number of iterations before escape (or max iterations if no escape)
sub calculate_tricorn_iterations {
    my ($C_re, $C_im, $max_iterations) = @_;
    
    my ($Z_re, $Z_im) = (0.0, 0.0);
    my $i;
    
    for ($i = 1; $i < $max_iterations; $i++) {
        # Calculate |Z|^2 = Z_re^2 + Z_im^2
        my ($Z_re2, $Z_im2) = ($Z_re * $Z_re, $Z_im * $Z_im);
        
        # Check escape condition: |Z|^2 >= ESCAPE_RADIUS_SQUARED
        last unless ($Z_re2 + $Z_im2 < $ESCAPE_RADIUS_SQUARED);
        
        # Calculate next iteration: conjugate squared
        # (a - bi)^2 = a^2 - 2abi - b^2 = a^2 - b^2 - 2abi
        # Zn+1 = (conj(Zn))^2 + C
        $Z_im = -2 * $Z_re * $Z_im + $C_im;  # Negative sign for conjugate
        $Z_re = $Z_re2 - $Z_im2 + $C_re;
    }
    
    return $i;
}

# Convert iteration count to ASCII character based on intensity
# Higher iteration count = darker character (point closer to set)
sub dot {
    my ($iterations) = @_;
    
    # Calculate index into intensity array
    # Use min to prevent array overflow
    my $index = int($iterations / $INTENSITIES_STEP + $ROUNDING_FACTOR);
    $index = min($index, $#INTENSITIES);
    
    return $INTENSITIES[$index];
}

# Validate input parameters
sub validate_inputs {
    die "Iterations must be positive\n" if $ITERATIONS <= 0;
    die "Width must be positive\n" if $SIZEX <= 0;
    die "Height must be positive\n" if $SIZEY <= 0;
    die "RE_MAX must be greater than RE_MIN\n" if $RE_MAX <= $RE_MIN;
    die "IM_MAX must be greater than IM_MIN\n" if $IM_MAX <= $IM_MIN;
    die "Palette must have at least one character\n" if @INTENSITIES == 0;
}

# Print help message
sub print_help {
    print <<HELP;
Julia Set Fractal Generator

Usage: $0 [OPTIONS]

Options:
    --iterations N     Maximum iterations (default: $ITERATIONS)
    --width N          Output width in characters (default: $SIZEX)
    --height N         Output height in characters (default: $SIZEY)
    --re-min F         Minimum real part of complex plane (default: $RE_MIN)
    --re-max F         Maximum real part of complex plane (default: $RE_MAX)
    --im-min F         Minimum imaginary part of complex plane (default: $IM_MIN)
    --im-max F         Maximum imaginary part of complex plane (default: $IM_MAX)
    --fractal-type T   Type of fractal: julia, mandelbrot, burningship, tricorn (default: julia)
    --k-re F           Real part of Julia constant K (default: $K_re, Julia only)
    --k-im F           Imaginary part of Julia constant K (default: $K_im, Julia only)
    --preset NAME      Use a preset Julia constant (overrides --k-re and --k-im, Julia only)
    --list-presets     List all available presets with descriptions
    --palette NAME     Color palette: default, simple, medium, detailed, extended (default: default)
    --output FILE      Save output to file instead of stdout
    --progress         Show progress indicator
    --help             Show this help message

Examples:
    $0 --iterations 500 --width 200 --height 50
    $0 --fractal-type mandelbrot --iterations 1000
    $0 --fractal-type burningship --width 200 --height 50
    $0 --fractal-type tricorn --output tricorn.txt
    $0 --fractal-type julia --preset seahorse --iterations 1000
    $0 --fractal-type julia --k-re -0.70176 --k-im -0.3842 --palette simple
    $0 --list-presets

HELP
}

# List all available Julia set presets
sub list_presets {
    print "Available Julia Set Presets:\n\n";
    
    # Sort presets alphabetically
    for my $name (sort keys %JULIA_PRESETS) {
        my $preset = $JULIA_PRESETS{$name};
        printf "  %-20s  K = %10.6f + %10.6fi\n", $name, $preset->{k_re}, $preset->{k_im};
        printf "  %-20s    %s\n\n", '', $preset->{description};
    }
    
    print "Usage: $0 --preset NAME [other options]\n";
    print "\nExample: $0 --preset seahorse --iterations 1000 --width 200\n";
}
