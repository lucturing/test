require 'rails_helper'

RSpec.describe Accounts::EnvironmentSetup do
  let(:account) { create(:account, skip_environment_setup: false) }

  subject { described_class.new(account: account) }

  describe '#process', :include_vault_client do
    it 'sets up bill info' do
      account.bill_info.destroy
      account.reload
      expect { subject.process }.to change(account, :bill_info).from(nil)
      subject.process
    end

    it 'sets up an internal counterparty for the account' do
      expect { subject.process }.to change { account.internal_counterparty }
        .from(nil)
        .to(a_kind_of(Counterparty))
    end

    it 'sets up limit restrictions' do
      lu = Limits::Upserter.new(limited_object: account)
      expect(lu).to receive(:process)
      expect(Limits::Upserter).to receive(:new).with(
        limited_object: account
      ).and_return lu
      subject.process
    end

    it 'sets the environment_setup_at timestamp if nil' do
      account.update(environment_setup_at: nil)
      Timecop.freeze(Time.current.beginning_of_minute) do
        expect { subject.process }.to change { account.environment_setup_at }
          .from(nil)
          .to(Time.current)
      end
    end
  end
end
