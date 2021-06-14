module Vault
  module Interfaces
    module Treasury
      class HealthCheck < Base
        RESOURCE = '/ping'
        FEATURE = 'tp_uptime'

        RESCUABLE = [
          Faraday::ConnectionFailed,
          Faraday::TimeoutError,
          OfflineDetectedError
        ]

        def online?
          SystemFeature.get(feature: FEATURE)&.value == 'up'
        end

        def get
          r = client.get(resource: RESOURCE)
          raise OfflineDetectedError.new if r.status == 503

          if !online?
            SlackNotifier.send(
              '*RESOLVED:* Treasury Prime API is UP',
              eng: true
            )
          end
          SystemFeature.set(feature: FEATURE, value: 'up')
          return 'up'
        rescue *RESCUABLE
          # try a second time just in case
          begin
            client.get(resource: RESOURCE)
          rescue StandardError
            if online?
              SlackNotifier.send(
                '*DOWN*: Treasury Prime API is DOWN',
                eng: true
              )
            end
            SystemFeature.set(feature: FEATURE, value: 'down')
            return 'down'
          end
        end
      end
    end
  end
end
