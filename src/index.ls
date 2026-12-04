module.exports =
  pkg:
    name: 'percent-list', version: '0.0.1'
    # lite: 不帶 d3 的 base. 補間改用 chart.anim, 可以逐格錄影 ( 見 @plotdb/chart utils/anim )
    extend: {name: "@makechart/base", version: "^0.2.2", path: "lite/index.html"}
    dependencies: []
    i18n:
      "zh-TW": "other": "其它"
  init: ({root, context, pubsub, t}) ->
    pubsub.fire \init, mod: mod {context, t}

mod = ({context, t}) ->
  {chart,wrapSvgText} = context
  {scale: Scale, debounce, anim: {join}} = chart.utils
  svgns = "http://www.w3.org/2000/svg"
  # 顏色 -> [r, g, b] ( 0~255 ), 交給 canvas 正規化各種寫法. 解析不了回傳 null
  ctx2d = document.createElement(\canvas).getContext(\2d)
  rgb-of = (c) ->
    if !c or c in <[transparent currentColor none]> => return null
    ctx2d.fillStyle = \#000
    ctx2d.fillStyle = c
    v = ctx2d.fillStyle
    if (m = /^#([0-9a-f]{2})([0-9a-f]{2})([0-9a-f]{2})$/i.exec v) => return [1 2 3].map -> parseInt m[it], 16
    if (m = /^rgba?\(([\d.]+),\s*([\d.]+),\s*([\d.]+)(?:,\s*([\d.]+))?\)/.exec v) =>
      return if m.4? and +m.4 == 0 => null else [1 2 3].map -> +m[it]
    null
  luma = (c) ->
    l = c.map -> v = it / 255; if v <= 0.03928 => v / 12.92 else Math.pow((v + 0.055) / 1.055, 2.4)
    0.2126 * l.0 + 0.7152 * l.1 + 0.0722 * l.2
  # 標籤用色塊顏色時, 太淡的顏色在淺色底上看不清楚: 逐步加深到亮度 0.3 以下 ( 對白底約 3:1 ).
  # 背景是深色時不動
  readable = (c, bg) ->
    if !(v = rgb-of c) => return c
    if (b = rgb-of bg) and luma(b) < 0.5 => return c
    if luma(v) <= 0.3 => return c
    for i from 0 til 20
      v = v.map -> it * 0.92
      if luma(v) <= 0.3 => break
    "rgb(#{v.map(-> Math.round it).join ','})"
  cfg = chart.utils.config.from({
    preset: \default
    label: \label
  })
  # 外觀選項. 預設值都維持原本的樣子 ( 間距 1px、色塊欄跟標籤欄平分寬度、折線、標籤在右 ).
  # label 是 preset 共用的物件, 這裡另建一份, 不改到別張圖
  cfg <<<
    bar:
      gap: type: \number, default: 1, min: 0, max: 20, step: 0.5, desc: {en: "gap between the bars ( px )", "zh-TW": "色塊之間的間距 ( px )"}
      radius: type: \number, default: 0, min: 0, max: 30, step: 0.5, desc: {en: "corner radius of the bars ( px ); limited to half of a bar's height", "zh-TW": "色塊的圓角半徑 ( px )；最多到色塊高度的一半"}
      width: type: \number, default: 1, min: 0.1, max: 5, step: 0.05, desc: {en: "how much of the free width goes to the bar column, relative to the label column; 1 splits it evenly, smaller makes a narrower bar", "zh-TW": "剩餘寬度分給色塊欄的比例，相對於標籤欄；1 為平分，越小色塊越窄"}
    link:
      style: type: \choice, values: <[elbow curve straight none]>, default: \elbow, desc: {en: "shape of the lines from the bars to the labels: elbow ( flat ends with a slanted middle ), curve, straight, or none", "zh-TW": "色塊到標籤的連接線形狀：elbow 折線 ( 兩端水平、中間斜線 )、curve 曲線、straight 直線、none 不畫"}
      width: type: \number, default: 1, min: 0.5, max: 10, step: 0.5, desc: {en: "thickness of the lines ( px )", "zh-TW": "連接線的粗細 ( px )"}
    label:
      show-name: type: \boolean, default: true, desc: {en: "show the name in the label", "zh-TW": "標籤顯示名稱"}
      show-percent: type: \boolean, default: true, desc: {en: "show the share in the label", "zh-TW": "標籤顯示百分比"}
      show-value: type: \boolean, default: false, desc: {en: "show the value in the label", "zh-TW": "標籤顯示數值"}
      # 套在占比 ( 0 到 1 ) 上. .1% 跟原本的 toFixed(1) 加 % 輸出完全一樣
      format: type: \format, default: '.1%', desc: {en: "number format of the share, applied to a ratio from 0 to 1, e.g. .1% shows 36.2%", "zh-TW": "百分比的數值格式，套用在 0 到 1 的比例上，例如 .1% 顯示為 36.2%"}
      value-format: type: \format, default: '', desc: {en: "number format of the value; empty shows numbers as is", "zh-TW": "數值的格式；空白表示照原樣顯示"}
      position: type: \choice, values: <[right left]>, default: \right, desc: {en: "put the labels on the right or the left of the bar", "zh-TW": "標籤放在色塊的右邊或左邊"}
      color: type: \color, default: \currentColor, desc: {en: "color of the label text", "zh-TW": "標籤文字的顏色"}
      follow-bar: type: \boolean, default: false, desc: {en: "use the color of each bar for its label, instead of the label color; colors too light to read are darkened", "zh-TW": "標籤文字改用各自色塊的顏色，不用上面的標籤顏色；太淡看不清的顏色會自動加深"}
  sample: ->
    raw: [
      "Bachchan Pandey", "The Good Maharaja", "Ramprasad Ki Tehrvi",
      "Madam Chief Minister", "Satya Sai Baba", "Lahore Confidential",
      "Sandeep Aur Pinky Faraar", "Silence... Can You Hear It?"
      "Hum Bhi Akele Tum Bhi Akele", "Radhe", "Shaadisthan",
      "Chandigarh Kare Aashiqui", "Gangubai Kathiawadi", "Attack",
      "The Battle of Bhima Koregaon", "Tadap", "Looop Lapeta"
      # 固定的數值 ( 不用亂數 ), 樣式縮圖與 og 圖每次產生才會一樣
      ].map (val, i) ~> {val: [97 88 81 74 66 59 52 47 41 36 31 26 22 18 14 10 7][i], name: val}
    binding:
      name: {key: \name}
      value: {key: \val}
  # 樣式預設集: 網站先把設定重設成預設值, 再深度合併 config. 所以只寫跟預設不同的部分,
  # 不寫配色 / 背景, 也不放資料相關的設定
  styles:
    * id: \default, name: {en: "Default", "zh-TW": "預設"}, config: {}
    * id: \cards, name: {en: "Rounded cards", "zh-TW": "圓角卡片"}
      config:
        bar: {gap: 5, radius: 6, width: 0.6}
        link: {style: \curve, width: 2}
    * id: \straight, name: {en: "Straight links, labels left", "zh-TW": "直線連接、標籤在左"}
      config:
        bar: {gap: 2}
        link: {style: \straight, width: 1.5}
        label: {position: \left}
    * id: \swatch, name: {en: "No links, colored labels", "zh-TW": "無連接線、標籤同色"}
      config:
        bar: {gap: 3, radius: 2, width: 0.25}
        link: {style: \none}
        label: {follow-bar: true}
    * id: \ribbon, name: {en: "Thick curves with values", "zh-TW": "粗曲線、附數值"}
      config:
        bar: {gap: 0, width: 0.5}
        link: {style: \curve, width: 3}
        label: {show-value: true}
  config: cfg
  # 段落 ( tab ) 的說明, key 是段落的路徑
  tabinfo:
    bar: desc: {en: "look of the stacked bar: gaps, rounded corners and width", "zh-TW": "堆疊色塊的外觀：間距、圓角與寬度"}
    link: desc: {en: "lines connecting each bar to its label", "zh-TW": "連接色塊與標籤的線"}
    label: desc: {en: "the list of labels: content, number formats, color and side", "zh-TW": "標籤清單：內容、數值格式、顏色與位置"}
  dimension:
    value: {type: \R, name: "value", priority: 20}
    name: {type: \N, name: "name", priority: 10}
  init: ->
    @g = Object.fromEntries <[view link legend]>.map ~> [it, @layout.get-group it]
    @tint = tint = new chart.utils.tint!
    @scale =
      y: Scale.linear!
    @layout.get-group \view .addEventListener \mousemove, (evt) ~>
      if !((n = evt.target) and n.nodeName.toLowerCase! == \rect) => return
      @idx = Array.from(n.parentNode.childNodes).indexOf(n)
      @render-debounced!
    @render-debounced = debounce 350, ~> @render!

  parse: ->
    @cfg.{}collapse.enabled = false
    @parsed = @data.map -> {} <<< it
    @parsed.sort (a,b) -> b.value - a.value
    if @cfg.collapse.enabled =>
      if @cfg.collapse.method == \count =>
        other = @parsed.splice(@cfg.collapse.threshold or 7)
        if other.length => @parsed.push {name: t("other"), value: other.reduce(((a,b) -> a + b.value),0)}
      else # == \percent
        [total,sum] = [@parsed.reduce(((a,b) -> a + b.value),0), 0]
        for idx from 0 til @parsed.length =>
          sum += @parsed[idx].value
          if (sum / total) > (@cfg.collapse.threshold or 0.75) => break
        other = @parsed.splice(idx + 1)
        if other.length => @parsed.push {name: t("other"), value: other.reduce(((a,b) -> a + b.value),0)}

    offset = 0
    for i from 0 til @parsed.length =>
      ret = @parsed[i]
      ret.offset = offset
      offset += ret.value
    @total = offset or 1

  resize: ->
    lc = @cfg.label or {}
    # 版面: 色塊欄分到的寬度比例、標籤在哪一邊. 預設值不留 inline style / class, 跟原本完全一樣
    bw = (@cfg.bar or {}).width
    @layout.get-node \view .style.flexGrow = if bw? and bw != 1 => "#bw" else ''
    @layout.get-node \view .parentNode.classList.toggle \label-left, (lc.position == \left)
    @layout.update false
    node = @layout.get-node \legend
    node.textContent = ""
    pfmt = chart.utils.format.from(lc.format or '.1%')
    vfmt = if lc.value-format => chart.utils.format.from(lc.value-format) else (-> "#it")
    @parsed.map ~>
      div = document.createElement \div
      parts = []
      if lc.show-name != false => parts.push it.name
      if lc.show-value => parts.push vfmt(it.value)
      if lc.show-percent != false => parts.push pfmt(it.value / @total)
      div.textContent = it.text = parts.join ' / '
      node.appendChild div

    @local.measure!
    @lbox = @layout.get-box \link
    box = @layout.get-box \view
    @layout.update false
    box = @layout.get-box \view
    [w,h] = [box.width, box.height]
    size = Math.min(w,h)
    @scale.y.range [0, box.height] .domain [0, @total]
    @resized = true


  render: ->
    # 標籤的位置是從 legend 那份 html 量出來的. 量是在 resize 做的, 但字型晚一步載入、
    # 根字級改變這類事情會讓文字重排卻不會觸發 resize, 量到的值就過期了 -
    # 過期的 rbox 會讓整組標籤往下飄, 一路飄到圖外. 每次畫之前重量一次, 就幾個
    # getBoundingClientRect, 本來 resize 也是這樣量的
    @local.measure!
    {total,cfg,layout,tint,scale,nboxes,rbox,lbox,resized} = @
    self = @
    picked-of = (d) ~> @local.picked-of d
    # partial: 每一條色塊沿寬度切, 左邊那段是被選中的部分. 色塊的高度 ( 也就是占比 )
    # 來自未篩選的全體, 所以別張圖的篩選不會讓這裡的項目消失或重排
    partial = (@subset.mode! == \partial) and !!@_subset
    # 預設照位置 ( 累積占比分 5 段 ) 上色. 色盤有 tag 時改照名稱上色, tag 才能指定類別的顏色 ( 整個色盤交給 tint, 不只色碼 )
    tagged = !!(@cfg? and @cfg.palette and (@cfg.palette.colors or []).some(-> it and it.tag and it.tag.length))
    color-of = (d, i) -> if tagged => tint.get(d.name) else tint.get Math.ceil(((d.offset + d.value/2) / total) * 5)
    ratio-of = (d) -> if !(d.subset and d.value) => 0 else (0 >? ((d.subset.value or 0) / d.value) <? 1)
    # 每次畫都依目前的色盤重新分配 ( 換色盤只會重畫, 不會再 parse ): reset → set → 依順序先分好.
    # 有 tag: 照名稱 ( 資料順序 ), tag 指定的在 set 時先佔好. 沒有: 5 段依序拿前 5 色,
    # 名稱不能先佔色號, 不然 5 段只好拿內插出來的顏色, 還會隨項目數量變
    @tint.reset!
    if @cfg? and @cfg.palette => @tint.set(if tagged => @cfg.palette else @cfg.palette.colors.map -> it.value or it)
    if tagged => @parsed.map ~> @tint.get it.name
    else [1 to 5].map ~> @tint.get it
    box = @layout.get-box \view
    offset = 0
    if (@idx?) and nboxes.length =>
      @idx = (@idx <? @nboxes.length - 1 >? 0)
      offset = nboxes[@idx]y - rbox.y
      last = nboxes[* - 1].y + nboxes[* - 1].height - rbox.y
      if last - offset < rbox.height => offset = last - rbox.height
      # offset 是「把標籤往上捲多少」, 給項目太多放不下時用的. 上面那條夾擠是不讓它捲過頭,
      # 但全部放得下時 last < rbox.height, 夾出來的是負數 - 負的等於往下推,
      # 整組標籤會被推到區塊底部然後掉出圖外. 全部放得下就不該捲, 也就是 0
      offset = offset >? 0

    tween = (n, attrs) ~> @anim.tween n, attrs, {duration: 350}
    drop = (n) ~>
      @anim.interrupt n
      n.remove!
    rj = join root: @g.view, tag: \rect, cls: \data, data: @parsed
    rj.exit.map drop
    bc = cfg.bar or {}
    gap = bc.gap ? 1
    # 圓角: 0 時不留 rx / ry ( 跟原本一樣 ); 否則限制在寬高的一半, 免得細的色塊變成橢圓角
    round = (n, w, h) ->
      r = (bc.radius or 0) <? w / 2 <? h / 2
      if r > 0 => <[rx ry]>.map -> n.setAttribute it, r
      else <[rx ry]>.map -> n.removeAttribute it
    hof = (d) -> (scale.y(d.offset + d.value) - scale.y(d.offset) - gap) >? 1
    rj.nodes.map (n, i) ->
      d = n.__data__
      n.setAttribute \x, 0
      n.setAttribute \y, scale.y(d.offset)
      n.setAttribute \width, box.width
      n.setAttribute \height, hof(d)
      round n, box.width, hof(d)
      n.setAttribute \fill-opacity, picked-of d
      c = color-of d, i
      n.setAttribute \fill, if partial => self.subset.color(c) else c
    # partial 的那一層: 蓋在上面但不吃事件, 點擊一律由底下那條處理
    subsets = if !partial => [] else @parsed
    sj = join root: @g.view, tag: \rect, cls: \subset, data: subsets
    sj.exit.map drop
    sj.enter.map (n) -> n.style.pointerEvents = \none
    sj.nodes.map (n, i) ->
      d = n.__data__
      n.setAttribute \x, 0
      n.setAttribute \y, scale.y(d.offset)
      n.setAttribute \width, box.width * ratio-of(d)
      n.setAttribute \height, hof(d)
      round n, box.width * ratio-of(d), hof(d)
      n.setAttribute \fill-opacity, picked-of d
      n.setAttribute \fill, color-of d, i

    lj = join root: @g.legend, tag: \g, cls: \label, data: @parsed
    lj.exit.map drop
    # 也帶 data class: host 代發 select 靠它 ( datum 有 _raw )
    lj.enter.map -> it.classList.add \data
    lc = cfg.label or {}
    lj.nodes.map (n, i) ->
      d = n.__data__
      # 文字顏色: 預設 ( currentColor ) 不設 fill, 沿用外層的文字顏色
      fill = if lc.follow-bar => readable(color-of(d, i), cfg.background) else if lc.color and lc.color != \currentColor => lc.color else null
      if fill => n.setAttribute \fill, fill else n.removeAttribute \fill
      if resized or n._text != d.text =>
        n._text = d.text
        node = layout.get-node \legend .childNodes[i]
        ret = wrap-svg-text node: node, use-range: true
        n.textContent = ""
        n.appendChild ret
      nbox = nboxes[i]
      y = nbox.y - rbox.y - offset
      tween n, do
        opacity: if y < 0 or y > rbox.height - nbox.height/2 => 0 else picked-of d
        transform: "translate(#{nbox.x - rbox.x}, #{nbox.y - rbox.y - offset})"
    kc = cfg.link or {}
    ls = kc.style or \elbow
    pj = join root: @g.link, tag: \path, data: (if ls == \none => [] else @parsed)
    pj.exit.map drop
    pj.enter.map (n) -> n.setAttribute \fill, \none
    # 標籤在左邊時整條線左右對調: 色塊端在右, 標籤端在左
    fx = if lc.position == \left => (-> lbox.width - it) else (-> it)
    pj.nodes.map (n, i) ->
      d = n.__data__
      n.setAttribute \stroke, color-of d
      n.setAttribute \stroke-width, kc.width ? 1
      x0 = fx 0
      x1 = fx lbox.width / 10
      xm = fx lbox.width / 2
      x2 = fx 9 * lbox.width / 10
      x3 = fx lbox.width
      y0 = scale.y(d.offset + d.value / 2)
      nbox = nboxes[i]
      y1 = (nbox.y - rbox.y) + (nbox.height / 2) - offset
      if Math.abs(y1 - y0) < 2 => y1 = y0
      path = switch ls
      | \curve => "M#x0 #y0 C#xm #y0 #xm #y1 #x3 #y1"
      | \straight => "M#x0 #y0 L#x3 #y1"
      | otherwise => "M#x0 #y0 L#x1 #y0 L#x2 #y1 L#x3 #y1"
      tween n, do
        d: path
        opacity: if y1 > (rbox.height) or y1 < 0 => 0 else picked-of d
    @resized = false

  # 這張圖自己的工具方法. `local` 是核心保留給圖表的位置, 核心不管裡面有什麼,
  # 建構時會綁到實例上, 所以呼叫端寫 `@local.xxx()` 就好
  local:

    # 量出每個標籤在 legend 那份 html 裡的位置. svg 的標籤照這份結果擺,
    # 所以這份一過期, 標籤就會擺錯地方
    measure: ->
      node = @layout.get-node \legend
      if !node or node.childNodes.length != @parsed.length => return
      @nboxes = @parsed.map (d,i) ~> node.childNodes[i].getBoundingClientRect!
      @rbox = node.getBoundingClientRect!

    # 這張圖自己不發 filter ( 點選由 host 用 select 代打 ), 但 host 會把選取灌回
    # binding.name.filter, 所以我們知道自己身上哪幾項被選中, 可以畫出來
    picked-of: (d) ->
      f = ((@binding.name or {}).filter or {}).value
      # f 是 [] 表示「什麼都沒選」, 跟「沒有篩選」不一樣
      if !f => return 1
      if d.name in f => 1
      else (((@cfg.common or {}).subset or {}).opacity ? 0.2)
