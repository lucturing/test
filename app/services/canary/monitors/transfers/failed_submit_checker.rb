module Canary
  module Monitors
    module Transfers
      class FailedSubmitChecker
        attr_reader :failed

        def initialize
          @failed = find_failed
        end

        def find_failed
          base =
            Transfer.where(
              created_at: 1.day.ago.beginning_of_day..Time.current,
              from: 'Counterparty'
            ).or(
              Transfer.where(
                created_at: 1.day.ago.beginning_of_day..Time.current,
                to: 'Counterparty'
              )
            )
          base.where.not(processed_at: nil)
        end

        def process
          return true if failed.empty?

          Escalations::Sre.notify(
            "#{failed.count} transfers failed to submit",
            { ids: failed.pluck(:id) }
          )

          msg =
            "Hey Admin,<br />There are #{
              failed.count
            } transfers(s) that failed to submit:<br /><ul>"
          failed.map do |xfer|
            msg +=
              "<li>Creator ID: #{xfer.creator_id} with Transfer ID ##{
                xfer.id
              }<li>"
          end

          Escalations::Email.notify(
            issue_type: 'Transfer Failure to Submit', message: msg
          )

          msg.gsub!('<br />', "\n").gsub!('<li>', "\n").gsub!('</li>', "\n")
          Escalations::Slack.notify(msg, channel: :cx)
          ErrorLog.create(
            data: { ids: failed.pluck(:id) },
            location: 'Canary::Monitors::Transfers::FailedSubmitChecker',
            message: 'Transfers failed to submit',
            no_notify: true
          )
        end
      end
    end
  end
end
