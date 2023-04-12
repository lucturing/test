require 'rails_helper'

RSpec.describe AccountApplications::Updater, :include_vault_client do
  let(:account_application) { create :account_application, :individual }

  let(:subject) do
    described_class.new(account_application: account_application)
  end

  describe '#process' do
    it 'proxies the call off to the TP default updater' do
      default =
        AccountApplications::Updaters::Tp::Default.new(
          account_application: account_application
        )
      expect(default).to receive(:process)
      expect(AccountApplications::Updaters::Tp::Default).to receive(:new).with(
        account_application: account_application
      ).and_return default
      subject.process
    end
  end
end
