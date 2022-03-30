require 'rails_helper'

RSpec.describe CheckDeposits::Responders::StatusChangeNotifier do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.last }
  let!(:deposit) do
    create :check_deposit, tp_status: status, account: account, creator: user
  end

  subject { described_class.new(check_deposit: deposit) }

  describe '#process' do
    context 'check has been sent, but not procesed by TP' do
      let(:status) { CheckDeposit::PENDING_STATUS }

      it 'creates a PENDING activity event' do
        expect { subject.process }.to change { ActivityEvent.count }.by(1)
        expect(
          ActivityEvent
            .where(event: Activity::CheckDeposits::Pending::EVENT)
            .pluck(:user_id)
        ).to match_array [user.id]
      end

      context 'other notifications have already been marked sent' do
        before { deposit.update(notifications_sent_at: Time.current) }

        it 'does not create an activity event' do
          expect { subject.process }.to_not change { ActivityEvent.count }
        end
      end
    end

    context 'check has been processed by TP' do
      let(:status) { CheckDeposit::SUBMITTED_STATUS }

      it 'creates a SUBMITTED activity event' do
        expect { subject.process }.to change { ActivityEvent.count }.by(1)
        expect(
          ActivityEvent
            .where(event: Activity::CheckDeposits::Submitted::EVENT)
            .pluck(:user_id)
        ).to match_array [user.id]
      end

      it 'marks notifications as sent' do
        expect { subject.process }.to change { deposit.notifications_sent_at }
          .from(nil)
      end
      context 'other notifications have already been marked sent' do
        before { deposit.update(notifications_sent_at: Time.current) }

        it 'does not create an activity event' do
          expect { subject.process }.to_not change { ActivityEvent.count }
        end
      end
    end

    context 'funds have arrived (SENT status)' do
      let(:status) { CheckDeposit::SENT_STATUS }

      it 'does not create an activity event' do
        expect { subject.process }.to_not change { ActivityEvent.count }
      end
    end

    context 'check has been returned' do
      let(:status) { CheckDeposit::RETURNED_STATUS }

      it 'creates a RETURNED activity event' do
        expect { subject.process }.to change { ActivityEvent.count }.by(2)
        expect(
          ActivityEvent
            .where(event: Activity::CheckDeposits::ReturnedError::EVENT)
            .pluck(:user_id)
        ).to contain_exactly(user.id)

        expect(
          ActivityEvent
            .where(
              event: Activity::CheckDeposits::PartnerDepositReturned::EVENT
            )
            .pluck(:user_id)
        ).to contain_exactly(user.partner.id)
      end
    end

    context 'check has errored' do
      let(:status) { CheckDeposit::ERRORED_STATUS }
      it 'creates an ERRORED activity event' do
        expect { subject.process }.to change { ActivityEvent.count }.by(2)
        expect(
          ActivityEvent
            .where(event: Activity::CheckDeposits::DepositError::EVENT)
            .pluck(:user_id)
        ).to contain_exactly(user.id)

        expect(
          ActivityEvent
            .where(event: Activity::CheckDeposits::PartnerDepositError::EVENT)
            .pluck(:user_id)
        ).to contain_exactly(user.partner.id)
      end
      context 'the status moved to error but should not notify' do
        before { deposit.update(no_error_notify: true) }

        it 'doesnt create an activity event' do
          expect { subject.process }.to_not change { ActivityEvent.count }
        end
      end
    end
  end
end
