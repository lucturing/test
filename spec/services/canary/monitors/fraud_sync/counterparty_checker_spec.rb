require 'rails_helper'

RSpec.describe Canary::Monitors::FraudSync::CounterpartyChecker do
  let(:three_days_ago) { Date.current.beginning_of_day - 3.days }
  let!(:synced_counterparty) do
    create :counterparty,
           :plaid,
           sardine_initially_synced_at: Time.current,
           created_at: three_days_ago,
           sardine_status: 'complete'
  end
  let!(:unsynced_counterparty) do
    create :counterparty,
           :plaid,
           sardine_initially_synced_at: nil,
           created_at: three_days_ago,
           sardine_status: 'failed'
  end

  let!(:too_old) do
    create :counterparty,
           :plaid,
           sardine_initially_synced_at: nil,
           created_at: three_days_ago - 1.day,
           sardine_status: 'failed'
  end

  let!(:too_young) do
    create :counterparty,
           :plaid,
           sardine_initially_synced_at: nil,
           created_at: three_days_ago + 1.day,
           sardine_status: 'failed'
  end

  describe '#process' do
    it 'sends an email w/unsynced counterparties that are 3 days old' do
      expect(Canary::Escalations::Email).to receive(:notify) do |args|
        expect(args[:issue_type]).to eq 'Sardine Counterparty Sync Incomplete'
        expect(args[:message]).to eq <<~MSG
        Hey Admin, <br />
        There are 1 recently created 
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
          <tr>
          <td>#{unsynced_counterparty.id}</td>
          <td>
            #{three_days_ago.strftime('%b %d %Y at %H:%M %z')}
          </td>
          <td>failed</td>
        </tr>

          </tbody>
        </table>
        MSG
      end

      subject.process
    end

    it 'creates an error log' do
      expect { subject.process }.to change { ErrorLog.count }.by 1
    end
  end
end
