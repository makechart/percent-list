# Change Logs

## v0.1.0

 - `sample` uses fixed values instead of random ones, so style thumbnails and og images are the same every time
 - add appearance options. all defaults keep the current look, so existing snapshots are unchanged:
   - `bar.gap` ( gap between bars, default 1 ), `bar.radius` ( corner radius, default 0 ),
     `bar.width` ( share of the free width for the bar column, relative to the labels, default 1 )
   - `link.style` ( `elbow` / `curve` / `straight` / `none`, default `elbow`, the current polyline ), `link.width` ( default 1 )
   - `label.show-name` / `label.show-percent` / `label.show-value`: what goes in a label ( default name and share )
   - `label.format` now takes effect: number format of the share, applied to a ratio from 0 to 1 ( default `.1%`, same output as before );
     `label.value-format` for the value ( default empty, as is )
   - `label.position` ( `right` / `left` ), `label.color` ( default `currentColor` ) and `label.follow-bar` ( use the bar color for the label;
     colors too light to read on a light background are darkened )
 - add `tabinfo` for the `bar`, `link` and `label` sections
 - add style presets ( `styles` ): default, cards, straight, swatch, ribbon. palette tags still decide the colors of tagged items
 - add test cases for each style ( `style-<id>`, with palette tags too ) and for each new option
 - upgrade `@plotdb/srcbuild` to `^0.1.13` and `@makechart/viewer` to `^0.0.10`, and override `@xlfont/choose` / `@xlfont/load` ( and the srcbuild under `@makechart/base` ) to newer versions, so `npm audit` reports nothing above moderate. build output is unchanged

## v0.0.6

 - fix bug: without palette tags, the 5 position bands got interpolated colors that changed with the number of items, because names had taken the palette colors first. the bands now use the first 5 palette colors; with tags, colors are assigned to names in order on every draw ( also when only the palette changes ). refresh the lock ( @plotdb/chart 3.19.0: names skip colors reserved by tags ). palette tags still decide the colors of the tagged items. snapshots updated


## v0.0.5

 - specify the `@makechart/base` version in `extend` ( `^0.2.2` ), instead of always loading the latest base ( main )


## v0.0.4

 - support `tag` in the palette: when any palette color has a tag, items are colored by name ( the whole palette goes to
   tint ), so a tag sets the color of that item. without tags, colors still follow the position ( cumulative share in 5 steps )
 - links use the same color as their bar
 - add `palette:tag` test case

## v0.0.3

 - extend the lite base ( `@makechart/base` `lite/index.html`, no d3 ): needs `@makechart/base` >= 0.2.0
   and `@plotdb/chart` >= 3.7.0. scales / shapes / transitions use `chart.utils`, and transitions run on
   `chart.anim`, so animation can be recorded frame by frame ( `anim.manual` / `step` )
 - add test cases ( `test/index.ls`, run with `npm test` via `@makechart/viewer` )


## v0.0.2

 - support subset presentation: `partial` splits each row along its width, the left part being
   the selected share
 - dim rows that are not selected, following `binding.name.filter`. the chart does not emit
   that filter itself ( the host stands in with the `select` event ), but it is told what is
   selected and can now draw it
 - fix bug: labels drifted out of the chart after hovering. the offset that scrolls the label
   list when there are too many to fit is clamped to `last - rbox.height`, which is negative
   when they all fit — and a negative offset pushes the whole group down and off the chart
 - fix bug: label positions are measured from a hidden html copy, but the measuring only
   happened in resize. a late web font or a changed root font size reflows that copy without
   triggering a resize, leaving the measurements stale and the labels misplaced. they are
   re-measured on every render now


## v0.0.1

init release
