# plfract

Render Mandelbrot and Julia fractals as ASCII art in your terminal with three small, standalone Perl scripts.

## Preview

```text
                                                   ''''''                      
                                                   ''''`'''                     
                                                '''`'^1^``''                    
                                             ''''''',$$$$`''''                  
                                          '`'''''`'''$$$~''''''''''             
                                        '''''$$'`$$$$$$$$$$$$'''''''            
                                      '''''''`$$$$$$$$$$$$$$$$$$$`''            
                            '''''  '''''''`$$$$$$$$$$$$$$$$$$$$$$''''           
                           '''''''''''''';`$$$$$$$$$$$$$$$$$$$$$$$$''           
                          '''''^''!'`''''$$$$$$$$$$$$$$$$$$$$$$$$$'''           
                         '''''`$$$$$$$$''$$$$$$$$$$$$$$$$$$$$$$$$$!''           
                    '''''''''f$$$$$$$$$$`$$$$$$$$$$$$$$$$$$$$$$$$$''            
              '''''''''''';$$$$$$$$$$$$$:$$$$$$$$$$$$$$$$$$$$$$$$'''            
              '''''''''''';$$$$$$$$$$$$$:$$$$$$$$$$$$$$$$$$$$$$$$'''            
                    '''''''''f$$$$$$$$$$`$$$$$$$$$$$$$$$$$$$$$$$$$''            
                         '''''`$$$$$$$$''$$$$$$$$$$$$$$$$$$$$$$$$$!''           
                          '''''^''!'`''''$$$$$$$$$$$$$$$$$$$$$$$$$'''           
                           '''''''''''''';`$$$$$$$$$$$$$$$$$$$$$$$$''           
                            '''''  '''''''`$$$$$$$$$$$$$$$$$$$$$$''''           
                                      '''''''`$$$$$$$$$$$$$$$$$$$`''            
                                        '''''$$'`$$$$$$$$$$$$'''''''            
                                          '`'''''`'''$$$~''''''''''             
                                             ''''''',$$$$`''''                  
                                                '''`'^1^``''                    
                                                   ''''`'''
```

## Requirements

- Perl 5.
- A terminal with a monospaced font. Use at least 160 columns to display all default renders without line wrapping.

The scripts use only Perl's standard `strict` and `warnings` pragmas. No CPAN modules, build step, or graphical environment are required.

## Quick start

Clone the repository and render the Mandelbrot set:

```sh
git clone https://github.com/lookee/plfract.git
cd plfract
perl m3.pl
```

Try the two Julia variants:

```sh
perl j3.pl
perl j4.pl
```

Each command prints one fractal to standard output and exits. To save a render as plain text:

```sh
perl m3.pl > mandelbrot.txt
```

## Available scripts

| Script | Fractal | Default size (columns × rows) | Iteration limit | Julia constant |
| --- | --- | --- | --- | --- |
| [`m3.pl`](m3.pl) | Mandelbrot | 160 × 40 | 1000 | — |
| [`j3.pl`](j3.pl) | Julia | 140 × 40 | 250 | `-0.835 - 0.2321i` |
| [`j4.pl`](j4.pl) | Julia | 160 × 40 | 600 | `-0.70176 - 0.3842i` |

## Customize a render

Settings are defined near the top of each script. Edit them directly; the scripts do not parse command-line options.

| Setting | Purpose |
| --- | --- |
| `$ITERATIONS` | Maximum iteration count. Higher values can reveal more detail near the boundary, at the cost of longer rendering time. |
| `$SIZEX`, `$SIZEY` | Output width in characters and height in lines. Reduce the width if your terminal wraps the image. |
| `$RE_MIN`, `$RE_MAX` | Horizontal range of the complex plane. |
| `$IM_MIN`, `$IM_MAX` | Vertical range of the complex plane. |
| `@INTENSITIES` | Character palette used to shade the fractal. Alternative palettes are included as comments. |
| `$K_re`, `$K_im` | Real and imaginary parts of the fixed Julia constant, available in `j3.pl` and `j4.pl`. |

For example, to fit a render into an 80-column terminal, change the size in the script:

```perl
my ($SIZEX, $SIZEY) = (80, 24);
```

To zoom into a region, narrow the real and imaginary ranges. Character cells are usually taller than they are wide, so the output dimensions also affect the apparent proportions.

## How it works

Each script samples a rectangular region of the complex plane and iterates `z = z² + c`:

- **Mandelbrot:** each sampled point supplies `c`, starting from `z = 0`.
- **Julia:** each sampled point supplies the initial `z`, while `c` is fixed by `$K_re` and `$K_im`.

Iteration stops when the squared magnitude reaches 4 or the iteration limit is reached. The iteration count selects a character from the palette, producing an ASCII approximation of the fractal.

## Author and license

Copyright © 2011 [Luca Amore](https://www.lucaamore.com).

Released under the GNU General Public License, version 3 or (at your option) any later version, as stated in the source headers. See [LICENSE](LICENSE) for the full license text.
