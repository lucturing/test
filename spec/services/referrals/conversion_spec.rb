require 'rails_helper'

RSpec.describe Referrals::Conversion do
  let(:user) { create :user, :with_partner }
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
    let!(:referral_log) do
      create :referral_log, token: token, referred_user: user
    end

    context 'when given a valid user, account and referral token' do
      let!(:older_referral_log) do
        create :referral_log,
               created_at: 5.minutes.ago,
               token: token,
               referred_user: user
      end

      let!(:older_partner_referral_log) do
        create :referral_log,
               created_at: 2.minutes.ago,
               token: token,
               referred_user: user
      end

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

      it 'invalidates other logs for this user or their partners' do
        expect { subject.convert }.to change {
            [
              older_referral_log.reload,
              older_partner_referral_log.reload
            ].pluck(:invalidated_at, :invalidated_reason)
          }
          .from([[nil, nil], [nil, nil]])
          .to(
            [
              [
                a_kind_of(Time),
                "Invalidated in favor of ReferralLog ##{referral_log.id}"
              ],
              [
                a_kind_of(Time),
                "Invalidated in favor of ReferralLog ##{referral_log.id}"
              ]
            ]
          )
      end
    end

    context 'when the log was created too long ago' do
      let(:referral_offer) do
        create :referral_offer,
               day_limit_from_impression_to_conversion_trigger: 10
      end
      let!(:referral_log) do
        create :referral_log,
               referral_offer: referral_offer,
               created_at: 11.days.ago,
               token: token
      end

      it 'does not mark the log as converted or associate an account' do
        expect { subject.convert }.to_not(
          change do
            ReferralLog.pluck(
              :converted_at,
              :referred_account_id,
              :invalidated_at
            )
          end
        )
      end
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

    context 'when the log was created too long ago' do
      let(:referral_offer) do
        create :referral_offer,
               day_limit_from_impression_to_conversion_trigger: 20
      end
      let!(:referral_log) do
        create :referral_log,
               referral_offer: referral_offer,
               converted_at: 21.days.ago,
               token: token
      end

      it 'does not mark the log as converted or associate an account' do
        expect { subject.convert }.to_not(
          change { ReferralLog.pluck(:converted_full_at, :invalidated_at) }
        )
      end
    end
  end
end
