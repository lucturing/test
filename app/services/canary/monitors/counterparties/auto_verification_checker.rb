module Canary
  module Monitors
    module Counterparties
      class AutoVerificationChecker
        attr_reader :counterparties

        def initialize
          find_stalled
        end

        def find_stalled
          @counterparties =
            Counterparty.for_canary_review.where(
              plaid_verification_status: 'pending_automatic_verification',
              created_at: 5.days.ago.beginning_of_day..5.days.ago.end_of_day
            )
        end

        def process
          return true if counterparties.empty?

          counterparties.map do |cp|
            next if cp.auth_passed? && cp.tp_id
            if cp.tp_id
              cp.update(plaid_verification_status: 'verified')
            elsif cp.auth_passed? && !cp.tp_id
              ::Counterparties::AchUpdater.new(counterparty: cp).process
              unless cp.reload.tp_id
                Escalations::Slack.notify(
                  "Counterparty ##{cp.id} Verification Stalled.",
                  channel: :canary
                )
                ErrorLog.create(
                  data: { id: cp.id },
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
