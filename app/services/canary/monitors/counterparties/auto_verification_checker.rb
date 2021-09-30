module Canary
  module Monitors
    module Counterparties
      class AutoVerificationChecker
        def counterparties
          @counterparties =
            Counterparty
              .where(
                plaid_verification_status: 'pending_automatic_verification',
                created_at: 5.days.ago.beginning_of_day..5.days.ago.end_of_day
              )
              .where.not(id: CanaryIgnore.counterparties.pluck(:object_id))
        end

        def process
          return true if counterparties.empty?

          counterparties.map do |cp|
            next if cp.auth_passed? && cp.external_keys.present?
            if cp.external_keys.present?
              cp.update(plaid_verification_status: 'verified')
            elsif cp.auth_passed? && cp.external_keys.empty?
              ::Counterparties::AchUpdater.new(counterparty: cp).process
              unless cp.reload.tp_id
                Escalations::Slack.notify(
                  "Counterparty ##{cp.id} Verification Stalled.",
                  channel: :canary
                )
                ErrorLog.create(
                  data: {
                    id: cp.id
                  },
                  location:
                    'Canary::Monitors::Counterparties::AutoVerificationChecker',
                  message: 'Counterparty auto verification stalled',
                  no_notify: true,
                  source: cp
                )
              end
            end
          end
        end
      end
    end
  end
end
