require 'rails_helper'

RSpec.describe Accounts::Locker do
  let!(:system_account) { create(:system_account_admin) }
  let!(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:partner) { create(:user) }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let(:lock_type) { 'hard' }
  let(:subject) do
    described_class.new(
      account: account,
      lock_type: lock_type,
      reason: 'bananas'
    )
  end

  before { account.users.last.destroy }

  describe '#new' do
    it 'requires an account argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#lock' do
    it 'generates an activity event for lock status' do
      expect(ActivityEvent).to receive(:create).with(
        event: Activity::Users::AccountLocked::EVENT,
        user: account.users.first,
        meta: {
          id: account.id,
          lock_causing_object_id: nil,
          lock_causing_object_type: nil
        }
      )
      subject.lock
    end

    context 'account isnt already locked' do
      it 'updates the expected lock fields for soft' do
        described_class.new(
          account: account,
          lock_type: 'soft',
          reason: 'spaghetti'
        ).lock
        expect(account.zeta_locked_at).to_not eq nil
        expect(account.lock_type).to eq 'soft'
        expect(account.lock_reason).to eq 'spaghetti'
        expect(
          account.users.select { |u| u.locked_at.present? }
        ).to match_array account.users
      end

      it 'updates the expected lock fields for hard' do
        subject.lock
        expect(account.zeta_locked_at).to_not eq nil
        expect(account.lock_type).to eq 'hard'
        expect(account.lock_reason).to eq 'bananas'
        expect(
          account.users.select { |u| u.locked_at.present? }
        ).to match_array account.users
      end
    end

    context 'is already soft locked' do
      it 'does nothing when trying to re-soft lock' do
        Timecop.freeze do
          t = Time.current
          account.update(zeta_locked_at: t, lock_type: 'soft')
          subject =
            described_class.new(account: account, lock_type: 'soft').lock

          expect { subject }.to_not change(ActivityEvent, :count)
          expect(account.zeta_locked_at).to eq t
        end
      end

      it 'goes through the hard lock steps when specified' do
        t = 5.minutes.ago
        account.update(zeta_locked_at: t, lock_type: 'soft')
        expect { subject.lock }.to change(ActivityEvent, :count).by(2)
        expect(account.zeta_locked_at).to_not eq nil
        expect(account.zeta_locked_at).to_not eq t
        expect(account.lock_type).to eq 'hard'
        expect(account.lock_reason).to eq 'bananas'
      end
    end

    context 'lock_causing_object is a transfer' do
      let(:cp) { create(:counterparty, creator: user) }
      let!(:xfer) do
        create(
          :transfer,
          creator: user,
          from: cp,
          to: account,
          amount_in_cents: 100_00,
          process_on: Date.today
        )
      end

      it 'updates the counterparty risk score if the transfer is from the counterparty' do
        expect(cp).to receive(:update_risk_score).with('high')
        subject.lock(lock_causing_object: xfer)
      end

      it 'does not update the counterparty risk score if the transfer is to the counterparty' do
        xfer.update(from: account, to: cp)
        expect(cp).to_not receive(:update_risk_score)
        subject.lock(lock_causing_object: xfer)
      end
    end

    it 'suspends cards when hard locked' do
      expect(subject).to receive(:suspend_cards)
      subject.lock
    end
  end

  describe '#unlock' do
    context 'with a locked account' do
      before { account.update(lock_type: 'hard', zeta_locked_at: Time.current) }

      it 'generates an activity event for unlock status' do
        user.update(locked_at: Time.now.utc)
        expect(ActivityEvent).to receive(:create).with(
          event: Activity::Users::AccountUnlocked::EVENT,
          user: user,
          meta: {
            id: account.id
          }
        )
        subject.unlock
      end

      it 'unsets lock fields' do
        subject.unlock
        expect(account.zeta_locked_at).to eq nil
        expect(account.lock_type).to eq nil
        expect(account.lock_reason).to eq nil
        expect(
          account.users.select { |u| u.locked_at.nil? }
        ).to match_array account.users
      end
    end
  end
end
