if ENV.fetch('FB_ACCESS_TOKEN', nil)
  FacebookAds.configure do |config|
    config.access_token = ENV.fetch('FB_ACCESS_TOKEN')
  end
end
