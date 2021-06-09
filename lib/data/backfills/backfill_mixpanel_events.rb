require 'uri'
require 'net/http'
require 'openssl'

errored_offsets = []

url = URI('https://api.mixpanel.com/import#past-events')

http = Net::HTTP.new(url.host, url.port)
http.use_ssl = true

request = Net::HTTP::Post.new(url)
request['Accept'] = 'text/plain'
request['Content-Type'] = 'application/x-www-form-urlencoded'
month = Date.parse('2021-04-01')
base =
  AnalyticsEvent.where(created_at: month.beginning_of_month..month.end_of_month)
    .order(created_at: :desc)
total_count = base.count

limit = 50
offset = 0
total_pages = (total_count.to_f / limit).ceil
page = 0

while page <= total_pages
  puts "#{page} / #{total_pages} - #{
         '%.1f' % ((page.to_f / total_pages) * 100)
       }%"
  event_data = []
  base.limit(limit).offset(offset).includes(user: :analytics_profile)
    .map do |evt|
    next unless evt.user && evt.user.analytics_profile
    event_data <<
      {
        'event' => evt.name,
        'properties' =>
          (evt.data || {}).merge(
            'distinct_id' => evt.user.analytics_profile.external_id,
            'token' => ENV['MIXPANEL_TOKEN'],
            'time' => evt.created_at.to_i
          )
      }
  end

  request = Net::HTTP::Post.new(url)
  request.basic_auth ENV['MIXPANEL_SECRET'], nil
  request['Accept'] = 'text/plain'
  request['Content-Type'] = 'application/x-www-form-urlencoded'
  request.body = "data=#{URI.encode(event_data.to_json)}&verbose=1"
  response = http.request(request)
  r = JSON.parse(response.read_body)
  if r['status'] != 1
    errored_offsets << offset
    puts 'failed'
  else
    puts 'g2g'
  end
  page += 1
  offset += limit
end

puts 'done'
