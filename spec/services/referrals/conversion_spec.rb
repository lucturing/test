require 'rails_helper'

RSpec.describe Referrals::Conversion do
  let(:user) { create :user }
  let(:token) { 'ABC123tokens-are-for-you-and-me' }
  let(:account) { nil }

  subject { described_class.new(user: user, token: token, account: account) }

  describe '#record' do
    let(:referral_log) { create :referral_log, token: token }

    context 'when given a valid user and referral token' do
      it 'associates the user with the referral log' do
        expect { subject.record }.to change {
            referral_log.reload.referred_user
          }
          .from(nil)
          .to(user)
      end
    end
  end

  describe '#convert' do
    let(:account) { create :account, owners: [user] }
    let(:referral_log) do
      create :referral_log, token: token, referred_user: user
    end

    context 'when given a valid user, account and referral token' do
      it 'marks the referral log as converted' do
        expect { subject.convert }.to change {
            referral_log.reload.converted_at
          }
          .from(nil)
          .to(a_kind_of(Time))
      end

      it 'associates the account with the referral log' do
        expect { subject.convert }.to change {
            referral_log.reload.referred_account
          }
          .from(nil)
          .to(account)
      end
    end

    context 'when the log was created too long ago' do
      it 'does not mark the log as converted or associate an account'
    end
  end

  describe '#convert_full' do
    let(:referral_log) do
      create :referral_log, token: token, referred_user: user
    end

    context 'when given a valid user and referral token' do
      it 'marks the referral log as converted fully' do
        expect { subject.convert_full }.to change {
            referral_log.reload.converted_full_at
          }
          .from(nil)
          .to(a_kind_of(Time))
      end

      it 'sets a process_on date' do
        expect { subject.convert_full }.to change {
            referral_log.reload.process_on
          }
          .from(nil)
          .to(Date.current + 1.day)
      end
    end

    context 'when the log was converted too long ago' do
      it 'does not mark the log as fully converted'
    end
  end
end
