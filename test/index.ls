# percent-list 的 test case ( @makechart/viewer 的 mctest )
names = <[Taipei Taichung Kaohsiung Tainan Taoyuan Hsinchu Keelung Chiayi Yilan Hualien Taitung Nantou Miaoli Changhua Yunlin Pingtung Penghu]>
# 每份資料用自己的種子, 跟產生的先後順序無關
mk = (n) ->
  rnd = mctest.random n
  raw: names.slice(0, n).map (name) -> {name, val: Math.round(rnd! * 1000)}
  binding: {name: {key: \name}, value: {key: \val}}
with-subset = (d) ->
  r = mctest.random 8
  d.subset = d.raw.map -> {name: it.name, val: Math.round(it.val * r!)}
  d

mctest.suite do
  size: [520, 360]
  # hover 的重畫有 350ms debounce
  quiet: 500
  data:
    few: mk 4
    many: mk 17
    subset: with-subset mk 8
  cases:
    * name: "few", data: \few
    * name: "many", data: \many
    # 色盤有 tag: 照名稱上色, 指定的類別是指定的顏色 ( 沒有 tag 時照位置 )
    * name: "palette:tag", data: \few
      config: palette: colors: [{value: \#111111, tag: <[Tainan]>}, \#e15c64, \#f7b26a, \#a0d7d2, \#8db1da]
      steps:
        * (c, ctx) -> ctx.wait 450
        * (c, ctx) ->
            dark = -> "#it".replace(/\s/g, '') in <[#111111 rgb(17,17,17)]>
            rects = Array.from(ctx.root.querySelectorAll 'rect.data')
            r = rects.find -> it.__data__ and it.__data__.name == \Tainan
            if !(r and dark r.getAttribute \fill) => throw new Error("Tainan: #{r and r.getAttribute \fill}, 應為 #111111")
            others = rects.filter(-> it != r).filter -> dark it.getAttribute \fill
            if others.length => throw new Error("其他類別也是 #111111")
    * name: "dim", data: \subset, config: {common: {subset: {mode: \dim}}}
    * name: "picked", data: \many
      steps: [(c) -> c.filter {name: {type: \index, value: <[Taipei Tainan]>}}]
    # 標籤放不下時, hover 某一條會把標籤捲到它那裡
    * name: "short", data: \many, size: [520, 200]
    * name: "hover-scroll", data: \many, size: [520, 200]
      steps:
        * (c, ctx) ->
            rects = ctx.root.querySelectorAll 'rect.data'
            rects[12].dispatchEvent new MouseEvent(\mousemove, {bubbles: true})
    * name: "update", data: \few
      steps: [(c) -> d = mk 6; c.set-raw d.raw, d.binding]

# lite 版才有: 用 anim 的 manual 時鐘拍動畫的中間格 ( d3 transition 拍不到 )
mctest.suite do
  size: [520, 360]
  quiet: 500
  data: {few: mk(4)}
  cases:
    * name: "anim:update-frames", data: \few
      steps: (c, ctx) ->
        d = mk 6
        c.set-raw d.raw, d.binding
        for i from 1 to 4
          c.anim.step 70
          ctx.capture "t#{i * 70}"

# 色盤有 tag 時, 指定的類別一定是指定的顏色 ( 套了樣式也一樣 )
tag-palette = colors: [{value: \#111111, tag: <[Tainan]>}, \#e15c64, \#f7b26a, \#a0d7d2, \#8db1da]
check-tag = (c, ctx) ->
  dark = -> "#it".replace(/\s/g, '') in <[#111111 rgb(17,17,17)]>
  rects = Array.from(ctx.root.querySelectorAll 'rect.data')
  r = rects.find -> it.__data__ and it.__data__.name == \Tainan
  if !(r and dark r.getAttribute \fill) => throw new Error("Tainan: #{r and r.getAttribute \fill}, 應為 #111111")
  others = rects.filter(-> it != r).filter -> dark it.getAttribute \fill
  if others.length => throw new Error("其他類別也是 #111111")

# 樣式預設集: 每個樣式一個 case, 套用方式比照編輯器 ( 合併 config 後重畫 ). 每一步之後 mctest 會自己等畫面穩定
style = (id) -> (c) ->
  c.config c.mod.styles.find(-> it.id == id).config
  c.resize!
  c.render!
mctest.suite do
  size: [520, 360]
  quiet: 500
  data: {mid: mk(8)}
  cases:
    * name: "style-default", data: \mid, steps: style(\default)
    * name: "style-cards", data: \mid, steps: style(\cards)
    * name: "style-straight", data: \mid, steps: style(\straight)
    * name: "style-swatch", data: \mid, steps: style(\swatch)
    * name: "style-ribbon", data: \mid, steps: style(\ribbon)
    # 樣式 + 有 tag 的色盤: 標籤同色的樣式, 色塊與標籤都要照 tag 上色
    * name: "style-swatch:palette-tag", data: \mid, config: {palette: tag-palette}
      steps:
        * style(\swatch)
        * check-tag
        * (c, ctx) ->
            g = Array.from(ctx.root.querySelectorAll 'g.label').find -> it.__data__ and it.__data__.name == \Tainan
            if !(g and "#{g.getAttribute \fill}".replace(/\s/g, '') in <[#111111 rgb(17,17,17)]>) =>
              throw new Error("Tainan 標籤: #{g and g.getAttribute \fill}, 應為 #111111")
    * name: "style-cards:palette-tag", data: \mid, config: {palette: tag-palette}
      steps: [style(\cards), check-tag]

# 個別的外觀選項
mctest.suite do
  size: [520, 360]
  quiet: 500
  data: {mid: mk(8)}
  cases:
    * name: "bar-gap", data: \mid, config: {bar: {gap: 6}}
    * name: "bar-radius", data: \mid, config: {bar: {gap: 4, radius: 8}}
    * name: "bar-width-narrow", data: \mid, config: {bar: {width: 0.2}}
    * name: "bar-width-wide", data: \mid, config: {bar: {width: 3}}
    * name: "link-curve", data: \mid, config: {link: {style: \curve}}
    * name: "link-straight", data: \mid, config: {link: {style: \straight}}
    * name: "link-none", data: \mid, config: {link: {style: \none}}
    * name: "link-width", data: \mid, config: {link: {width: 3}}
    * name: "label-color", data: \mid, config: {label: {color: \#2266aa}}
    * name: "label-follow-bar", data: \mid, config: {label: {follow-bar: true}}
    * name: "label-content-value", data: \mid, config: {label: {show-name: true, show-percent: false, show-value: true, value-format: ','}}
    * name: "label-content-all", data: \mid, config: {label: {show-value: true}}
    * name: "label-format", data: \mid, config: {label: {format: '.0%'}}
    * name: "label-left", data: \mid, config: {label: {position: \left}}
    * name: "label-left-curve", data: \mid, config: {label: {position: \left}, link: {style: \curve}}
