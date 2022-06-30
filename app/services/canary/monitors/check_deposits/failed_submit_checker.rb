module Canary
  module Monitors
    module CheckDeposits
      class FailedSubmitChecker
        def failed
          @failed ||=
            CheckDeposit
              .where(created_at: 1.month.ago.beginning_of_day..1.minute.ago)
              .where(tp_id: nil, tp_error: nil)
              .where.not(tp_status: 'canceled')
              .where.not(id: CanaryIgnore.check_deposits.pluck(:object_id))
        end

        def process
          return true if failed.empty?

          Escalations::Sre.notify(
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
            issue_type: 'Check Deposit Fail to Submit',
            message: msg
          )
          ['<br />', '<ul>', '</ul>', '<li>', '</li>'].map do |to_remove|
            msg.gsub!(to_remove, "\n")
          end

          Escalations::Slack.notify(msg, channel: :eng)
          Escalations::Slack.notify(msg, channel: :cx)

          ErrorLog.create(
            data: {
              ids: failed.pluck(:id)
            },
            location: self.class.name,
            message: 'Check Deposits failed to submit',
            no_notify: true
          )
        end
      end
    end
  end
end
