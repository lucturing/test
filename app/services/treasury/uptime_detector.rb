module Treasury
  class UptimeDetector < Base
    RESOURCE = '/setting'
    FEATURE = 'tp_uptime'

    def self.check
      SlackNotifier.send('Checking TP Uptime') unless Rails.env == 'test'
      client.get(resource: "#{RESOURCE}")
      if SystemFeature.get(feature: FEATURE)&.value != 'up'
        SlackNotifier.send('RESOLVED: Treasury Prime API is UP', eng: true)
      end
      SystemFeature.set(feature: FEATURE, value: 'up')
    rescue Net::ReadTimeout
      SystemFeature.set(feature: FEATURE, value: 'down')
      SlackNotifier.send('DOWNTIME: Treasury Prime API is DOWN', eng: true)
    end
  end
end
