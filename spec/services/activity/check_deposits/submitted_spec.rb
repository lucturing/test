require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::CheckDeposits::Submitted do
  let(:user_team) { create(:team) }
  let(:account) { create(:account, :miser) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end
  let!(:sansa) { account.users.first }
  let(:user) { account.users.last }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'partner_deposit_submitted',
      meta: {
        id: check_deposit.id
      }
    )
  end
  let(:check_deposit) do
    create :check_deposit,
           creator: sansa,
           amount_in_cents: 3000,
           account: account
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    # @todo - fix these without stubbing, and without shared examples please
    # it 'sends an email to each user on the account' do
    #   expect(check_deposit).to receive_message_chain(
    #     :account,
    #     :users
    #   ).and_return [sansa]
    #   expect(subject).to receive(:deposit)
    #     .at_least(1)
    #     .times
    #     .and_return(check_deposit)
    #   expect(CheckDepositMailer).to receive(:submitted)
    #     .with(check_deposit: check_deposit, user: sansa)
    #     .and_call_original
    #   subject.process
    # end
    # it_behaves_like 'an activity that creates an alert' do
    #   let(:title) { "#{sansa.first_name} deposited a check 🏦" }
    #   let(:body) do
    #     "We'll let you know when it arrives (usually around 3 business days)."
    #   end
    #   let(:source) { check_deposit }
    #   let(:meta) { event.meta.merge(grouping: 'check_deposit') }
    #   let(:team) { user_team }
    # end
    # it 'triggers a push notification for the partner' do
    #   creator =
    #     PushNotifications::Creator.new(
    #       user: sansa,
    #       title: 'blah',
    #       body: '',
    #       event: 'event'
    #     )
    #   expect(creator).to receive(:create)
    #   expect(PushNotifications::Creator).to receive(:new).with(
    #     user: user,
    #     title: "#{sansa.first_name} deposited a check 🏦",
    #     body:
    #       "We'll let you know when it arrives (usually around 3 business days).",
    #     event: 'check_deposit_submitted',
    #     meta: {
    #       'id' => check_deposit.id,
    #       :grouping => 'check_deposit',
    #       :team_id => user_team.id,
    #       :alert_id => a_kind_of(Integer)
    #     }
    #   ).and_return creator
    #   subject.process
    # end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
