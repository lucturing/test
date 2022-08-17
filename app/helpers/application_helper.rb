module ApplicationHelper
  def admin_time(time, no_conversion: false)
    return '' unless time
    f = '%m/%d/%Y %I:%M%P %Z'
    if current_admin && !no_conversion
      time
        .in_time_zone(current_admin.time_zone || 'Pacific Time (US & Canada)')
        .strftime(f)
    else
      time.strftime(f)
    end
  end

  def route_to_pfm(path)
    case ENV['SERVER_ENV']
    when 'development'
      "http://localhost:5000#{path}"
    when 'staging'
      "http://staging.askzeta.com#{path}"
    when 'production'
      "http://www.askzeta.com#{path}"
    else
      path
    end
  end

  def route_to_askzeta(path)
    host_url = ENV.fetch('ASKZETA_URL', 'https://askzeta.com')
    "#{host_url}/#{path}".gsub(%r{(https?:\/\/[\w\.]+)\/\/(.+)}, '\1/\2')
  end

  def deeplink_to_app(path)
    host = ENV.fetch('WEB_HOST', 'card.askzeta.com')
    "https://#{host}/#{path}".gsub(%r{(https?:\/\/[\w\.]+)\/\/(.+)}, '\1/\2')
  end

  def cents_to_dollars(amt = 0)
    ('%.2f' % (amt.to_i.to_f / 100))
      .reverse
      .gsub(/(\d{3})(?=\d)/, '\\1,')
      .reverse
  end

  def cents_to_rounded_dollar_string(amt = nil)
    return if amt.blank?

    amount = (amt.to_i.to_f / 100).round
    amount.positive? ? "$#{amount}" : "-$#{amount}"
  end

  def cents_to_dollars_string(amt, include_plus: false)
    amount = cents_to_dollars(amt)
    if amt.to_i < 0
      "- $#{amount.gsub('-', '')}"
    else
      "#{include_plus ? '+ ' : ''}$#{amount}"
    end
  end

  def name_as_ownership(name)
    name.last == 's' ? "#{name}'" : "#{name}'s"
  end

  def possessive(str)
    str + ('s' == str[-1, 1] ? "'" : "'s")
  end

  def dollars_to_cents_int(amt)
    (BigDecimal(amt) * 100).to_i
  end

  def multi_partner_name_string(partners = [])
    return nil if partners.empty?
    return "#{partners.first.first_name}" if partners.count == 1

    partner_string = ''

    partners.each_with_index do |p, i|
      partner_string += ', ' if i == 1 && partners.length > 2
      partner_string += ' & ' if partners.length - 1 == i
      partner_string += p.first_name
    end
    partner_string.squish
  end
end
