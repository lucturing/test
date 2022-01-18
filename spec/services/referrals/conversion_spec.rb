require 'rails_helper'

RSpec.describe Referrals::Conversion do
  let(:user) { create :user }
  let(:token) { 'ABC123tokens-are-for-you-and-me' }
  let(:referral_log) { create :referral_log, token: token }

  subject { described_class.new(user: user, token: token) }

  describe '#convert' do
    context 'when given a valid user and referral token' do
      it 'marks the referral log as converted' do
        expect { subject.convert }.to change {
            referral_log.reload.converted_at
          }
          .from(nil)
          .to(a_kind_of(Time))
      end

      it 'associates the user with the referral log' do
        expect { subject.convert }.to change {
            referral_log.reload.referred_user
          }
          .from(nil)
          .to(user)
      end
    end
  end
end
