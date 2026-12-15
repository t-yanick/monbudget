module ApplicationHelper
  NBSP = " ".freeze

  # 25000 -> "25 000 FCFA" ; sign: true -> "+25 000 FCFA" / "-25 000 FCFA"
  def fcfa(amount, sign: false)
    n = amount.to_i
    digits = number_with_delimiter(n.abs, delimiter: NBSP)
    prefix = if n.negative? then "-"
             elsif sign && n.positive? then "+"
             else ""
             end
    "#{prefix}#{digits}#{NBSP}FCFA"
  end

  def amount_class(value)
    value.to_i.negative? ? "negative" : "positive"
  end

  def day_label(date)
    if date == Date.current then "Aujourd'hui"
    elsif date == Date.yesterday then "Hier"
    else l(date, format: :long)
    end
  end

  def field_error(record, attribute)
    message = record.errors[attribute].first
    tag.p(message, class: "field-error") if message
  end

  def field_class(record, attribute, base = "input")
    record.errors[attribute].any? ? "#{base} has-error" : base
  end

  def progress_class(percent)
    if percent >= 100 then "danger"
    elsif percent >= 80 then "warning"
    else "ok"
    end
  end

  def nav_item(label, path, icon, key)
    active = controller_name == key
    link_to path, class: ["nav-item", ("active" if active)].compact.join(" "), aria: { current: (active ? "page" : nil) } do
      tag.span(icon, class: "ico", aria: { hidden: true }) + tag.span(label)
    end
  end

  def logo_mark(size: 40, dark: false)
    stroke = dark ? "#ffffff" : "#0b2545"
    render "shared/logo", size: size, stroke: stroke
  end

  def page_header(title, back: nil, &block)
    render "shared/page_header", title: title, back: back, actions: (block ? capture(&block) : nil)
  end
end
