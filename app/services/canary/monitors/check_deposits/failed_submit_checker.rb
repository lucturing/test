module Canary
  module Monitors
    module CheckDeposits
      class FailedSubmitChecker
        attr_reader :failed

        def initialize
          @failed = find_failed
        end

        def find_failed
          CheckDeposit.for_canary_review.where(
            created_at: 1.month.ago.beginning_of_day..1.minute.ago
          ).where(tp_id: nil)
        end

        def process
          return true if failed.empty?

          Escalations::Sre.new.send(
            "#{failed.count} check deposits failed to submit",
            { ids: failed.pluck(:id) }
          )

          msg =
            "Hey Admin,<br />There are #{
              failed.count
            } check deposit(s) that failed to submit:<br /><ul>"
          failed.map do |ck|
            msg +=
              "<li>Creator ID: #{ck.creator_id} with Check Deposit ID ##{
                ck.id
              } submitted #{ck.created_at.iso8601} with status #{
                ck.tp_status || 'nil'
              }<li>"
          end

          Escalations::Email.notify(
            issue_type: 'Check Deposit Fail to Submit', message: msg
          )

          msg.gsub!('<br />', "\n").gsub!('<li>', "\n").gsub!('</li>', "\n")
          Escalations::Slack.notify(msg, channel: :cx)

          ErrorLog.create(
            data: { ids: failed.pluck(:id) },
            location: 'Canary::Monitors::CheckDeposits::FailedSubmitChecker',
            message: 'Check Deposits failed to submit',
            no_notify: true
          )
        end
      end
    end
  end
end
