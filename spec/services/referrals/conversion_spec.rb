require 'rails_helper'

RSpec.describe Referrals::Conversion do
  let(:user) { create :user, :with_partner }
  let(:partner) { user.onboarding_partner }
  let(:token) { 'ABC123tokens-are-for-you-and-me' }
  let(:account) { nil }
  subject { described_class.new(user: user, token: token, account: account) }

  describe '#record' do
    let(:referral_log) do
      create :referral_log, created_at: 1.minute.ago, token: token
    end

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
    let(:account) { create :account, owners: [user, partner] }
    let!(:referral_log) do
      create :referral_log,
             token: token,
             created_at: 5.minutes.ago,
             referred_user: user
    end

    context 'when given a valid user, account and referral token' do
      let!(:newer_partner_referral_log) do
        create :referral_log, token: token, referred_user: partner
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
            newer_partner_referral_log
              .reload
              .slice(:invalidated_at, :invalidated_reason)
              .values
          }
          .from([nil, nil])
          .to(
            [
              a_kind_of(Time),
              "Invalidated on conversion of Account ##{account.id}"
            ]
          )
      end

      it 'processes the parent links fraud analysis' do
        analyzer_double = instance_double('::Fraud::Referrals::LinkAnalyzer')
        expect(::Fraud::Referrals::LinkAnalyzer).to receive(:new)
          .with(referral_log.referral_link)
          .at_least(1)
          .times { analyzer_double }
        expect(analyzer_double).to receive(:process).at_least(1).times

        subject.convert
      end

      context 'when a link has no maximum conversion count' do
        let(:offer) { create :referral_offer, max_conversion_count: nil }
        let(:link) { create(:referral_link, referral_offer: offer) }
        let!(:prev_log) do
          create :referral_log, converted_at: Time.current, referral_link: link
        end
        it 'does not mark the link as consumed' do
          expect { subject.convert }.to_not(
            change { link.reload.consumed_at? }.from(false)
          )
        end
      end

      context 'when a link has a maximum conversion count' do
        let(:offer) { create :referral_offer, max_conversion_count: 2 }
        let(:link) { create(:referral_link, referral_offer: offer) }
        let!(:referral_log) do
          create :referral_log,
                 token: token,
                 created_at: 5.minutes.ago,
                 referred_user: user,
                 referral_link: link
        end
        context 'max has not yet been reached' do
          it 'does not mark the link as consumed' do
            expect { subject.convert }.to_not(
              change { link.reload.consumed_at? }.from(false)
            )
          end
        end

        context 'max has been reached' do
          let!(:prev_log) do
            create :referral_log,
                   converted_at: Time.current,
                   referral_link: link
          end

          it 'marks the link as consumed' do
            expect { subject.convert }.to(
              change { link.reload.consumed_at? }.from(false).to(true)
            )
          end
        end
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
    context 'for an affiliate referral link' do
      let(:link) { create(:referral_link, owner: create(:affiliate)) }
      let!(:referral_log) do
        create :referral_log,
               referred_user: user,
               referral_link: link,
               token: token
      end

      it 'does not send activity events' do
        expect { subject.convert_full }.to_not(
          change do
            ActivityEvent.where(
              event: [
                Activity::Referrals::ReferrerConvertedFull::EVENT,
                Activity::Referrals::ReferredConvertedFull::EVENT
              ]
            ).count
          end
        )
      end
    end

    context 'for a users referral link' do
      let!(:referral_log) do
        create :referral_log, token: token, referred_user: user
      end

      context 'when given a valid user and referral token' do
        it 'sends activity events' do
          expect { subject.convert_full }.to(
            change do
              ActivityEvent.where(
                event: [
                  Activity::Referrals::ReferrerConvertedFull::EVENT,
                  Activity::Referrals::ReferredConvertedFull::EVENT
                ]
              ).count
            end.by(2)
          )
        end

        context 'when payout for referred is $0' do
          let(:referral_offer) do
            create :referral_offer,
                   referrer_payout_in_cents: 0,
                   referred_payout_in_cents: 0,
                   day_limit_from_conversion_to_payout: 30
          end

          let!(:referral_log) do
            create :referral_log,
                   referral_offer: referral_offer,
                   converted_at: 1.day.ago,
                   token: token,
                   referred_user: user
          end

          it 'does not send activity events' do
            expect { subject.convert_full }.to_not(
              change do
                ActivityEvent.where(
                  event: [
                    Activity::Referrals::ReferrerConvertedFull::EVENT,
                    Activity::Referrals::ReferredConvertedFull::EVENT
                  ]
                ).count
              end
            )
          end
        end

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
            .to(Date.current + 1.week)
        end

        it 'processes the parent links fraud analysis' do
          analyzer_double = instance_double('::Fraud::Referrals::LinkAnalyzer')
          expect(::Fraud::Referrals::LinkAnalyzer).to receive(:new)
            .with(referral_log.referral_link) { analyzer_double }
          expect(analyzer_double).to receive(:process)

          subject.convert_full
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
          expect { subject.convert_full }.to_not(
            change { ReferralLog.pluck(:converted_full_at, :invalidated_at) }
          )
        end
      end
    end
  end
end
