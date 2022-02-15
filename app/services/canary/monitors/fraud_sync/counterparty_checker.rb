module Canary
  module Monitors
    module FraudSync
      class CounterpartyChecker
        def unsynced
          @unsynced ||=
            Counterparty
              .plaid
              .where(
                sardine_initially_synced_at: nil,
                created_at: 3.days.ago.beginning_of_day..3.days.ago.end_of_day
              )
              .where.not(plaid_data_first_load_at: nil)
              .where.not(id: CanaryIgnore.counterparties.pluck(:object_id))
        end

        def process
          return true if unsynced.empty?

          msg = <<~MSG
            Hey Admin, <br />
            There are #{unsynced.count} recently created 
            Counterparties that could not be synced to Sardine:<br />
            <table>
              <thead>
                <th>
                  <td>ID</td>
                  <td>Created On</td>
                  <td>Sardine Status</td>
                </th>
              </thead>
              <tbody>
              #{unsynced.map { |cp| <<~ROW }.join('\n')}
                <tr>
                  <td>#{cp.id}</td>
                  <td>
                    #{cp.created_at.strftime('%b %d %Y at %H:%M %z')}
                  </td>
                  <td>#{cp.sardine_status}</td>
                </tr>
                ROW
              </tbody>
            </table>
            MSG

          Escalations::Email.notify(
            issue_type: 'Sardine Counterparty Sync Incomplete',
            message: msg
          )

          ErrorLog.create(
            data: {
              ids: unsynced.pluck(:id)
            },
            location: self.class.name,
            message: 'Sardine Counterparty Sync Incomplete'
          )
        end
      end
    end
  end
end
