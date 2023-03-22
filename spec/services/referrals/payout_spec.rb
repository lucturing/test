require 'rails_helper'

RSpec.describe Referrals::Payout do
  let_it_be(:referrer) { create :user, :with_account }
  let_it_be(:referrer_account) { referrer.accounts.last }
  let_it_be(:referred) { create :user, :with_account }
  let_it_be(:referred_account) { referred.accounts.last }
  let_it_be(:offer, reload: true) do
    create :referral_offer,
           max_referrer_payout_in_cents: 100_00,
           referrer_payout_in_cents: 25_00,
           referred_payout_in_cents: 10_00
  end
  let_it_be(:link) do
    create :referral_link, referral_offer: offer, owner: referrer
  end
  let_it_be(:log) do
    create :referral_log,
           referral_link: link,
           referred_user: referred,
           referred_account: referred_account,
           referrer_payout_in_cents: offer.referrer_payout_in_cents,
           referred_payout_in_cents: offer.referred_payout_in_cents,
           converted_full_at: Time.current
  end

  let_it_be(:fees_account) do
    create :internal_account, key: 'funding-book-mirror'
  end

  subject { described_class.new(referral_log: log) }

  describe '#process', :include_vault_client do
    context 'valid, unprocessed log with a process_on date set' do
      it 'creates an internal adjustment for the referrer' do
        expect { subject.process }.to (
          change { InternalAdjustment.where(to: referrer.accounts).count }.by(1)
        )

        expect(
          InternalAdjustment.find_by(to: referrer.accounts)
        ).to have_attributes(
          creator: Admin.system_account,
          code: described_class::REFERRER_CODE,
          to: referrer_account,
          from: fees_account,
          amount_in_cents: 25_00,
          source: log,
          idempotency_key: "referral_conversion_referrer_#{log.id}"
        )
      end

      it 'creates an internal adjustment for the referred user' do
        expect { subject.process }.to (
          change { InternalAdjustment.where(to: referred.accounts).count }.by(1)
        )

        expect(
          InternalAdjustment.find_by(to: referred.accounts)
        ).to have_attributes(
          creator: Admin.system_account,
          code: described_class::REFERRED_CODE,
          to: referred_account,
          from: fees_account,
          amount_in_cents: 10_00,
          source: log,
          idempotency_key: "referral_conversion_referred_#{log.id}"
        )
      end

      it 'marks the referral log as processed' do
        subject.process

        expect(log.reload).to have_attributes(
          processed_at: a_kind_of(Time),
          actual_referrer_payout_in_cents: 25_00,
          referrer_payout_cap_utilization: 25_00,
          referrer_payout_code: ReferralLog::EARNED_STATUS,
          referred_payout_in_cents: 10_00,
          referred_payout_code: ReferralLog::EARNED_STATUS,
          payout_cancellation_reason: nil
        )
      end

      context 'referral offer has $0 referrer payout' do
        before do
          offer.update(referrer_payout_in_cents: 0)
          log.update(referrer_payout_in_cents: 0)
        end

        it 'marks the referral log as processed' do
          subject.process

          expect(log.reload).to have_attributes(
            processed_at: a_kind_of(Time),
            actual_referrer_payout_in_cents: 0,
            referrer_payout_cap_utilization: 0,
            referrer_payout_code: ReferralLog::EARNED_STATUS,
            referred_payout_in_cents: 10_00,
            referred_payout_code: ReferralLog::EARNED_STATUS,
            payout_cancellation_reason: nil
          )
        end

        it 'does not attempt to pay out the referrer' do
          expect { subject.process }.to_not(
            change { InternalAdjustment.where(to: referrer.accounts).count }
          )
        end
      end

      context 'referral offer has $0 referred payout' do
        before do
          offer.update(referred_payout_in_cents: 0)
          log.update(referred_payout_in_cents: 0)
        end

        it 'marks the referral log as processed' do
          subject.process

          expect(log.reload).to have_attributes(
            processed_at: a_kind_of(Time),
            actual_referrer_payout_in_cents: 25_00,
            referrer_payout_cap_utilization: 25_00,
            referrer_payout_code: ReferralLog::EARNED_STATUS,
            referred_payout_in_cents: 0,
            referred_payout_code: nil,
            payout_cancellation_reason: nil
          )
        end

        it 'does not attempt to pay out the referred user' do
          expect { subject.process }.to_not(
            change { InternalAdjustment.where(to: referred.accounts).count }
          )
        end
      end
    end

    context 'already processed' do
      before { log.update!(processed_at: Time.current) }
      it 'does not attempt to make a payout or update processed_at timestamp' do
        expect { subject.process }.to_not(
          change { [InternalAdjustment.count, log.reload.processed_at] }
        )
      end
    end

    context 'affiliate' do
      before { link.update(owner: create(:affiliate)) }

      it 'does not attempt to make a payout to referrer' do
        expect { subject.process }.to_not(
          change { [InternalAdjustment.where.not(to: referred.accounts).count] }
        )
      end

      it 'pays out the referred user' do
        expect { subject.process }.to (
          change { InternalAdjustment.where(to: referred.accounts).count }.by(1)
        )
      end
    end

    context 'referrer account ineligible' do
      before { referrer_account.update!(close_requested_at: Time.current) }

      it 'does not create an internal adjustment for referrer' do
        expect { subject.process }.to_not(
          change { InternalAdjustment.where(to: referrer.accounts).count }
        )
      end

      it 'pays out the referred user' do
        expect { subject.process }.to (
          change { InternalAdjustment.where(to: referred.accounts).count }.by(1)
        )
      end

      it 'creates an error log' do
        expect { subject.process }.to change { ErrorLog.count }.by(1)
        expect(ErrorLog.where(source: log).last).to have_attributes(
          location: "#{described_class.name}#pay_referrer",
          message:
            'Cannot pay out referral: No eligible referrer account found',
          data: {
            referrer_user_id: referrer.id,
            referred_user_id: referred.id,
            referred_account_id: log.referred_account_id,
            referral_offer_id: offer.id,
            referral_link_id: link.id,
            referral_log_id: log.id
          }.as_json
        )
      end
    end

    context 'referred account ineligible' do
      before { referred_account.update!(close_requested_at: Time.current) }

      it 'does not create an internal adjustment for referred' do
        expect { subject.process }.to_not(
          change { InternalAdjustment.where(to: referred.accounts).count }
        )
      end

      it 'pays out the referrer user' do
        expect { subject.process }.to (
          change { InternalAdjustment.where(to: referrer.accounts).count }.by(1)
        )
      end

      it 'creates an error log' do
        expect { subject.process }.to change { ErrorLog.count }.by(1)
        expect(ErrorLog.where(source: log).last).to have_attributes(
          location: "#{described_class.name}#pay_referred",
          message:
            'Cannot pay out referral: No eligible referred account found',
          data: {
            referrer_user_id: referrer.id,
            referred_user_id: referred.id,
            referred_account_id: log.referred_account_id,
            referral_offer_id: offer.id,
            referral_link_id: link.id,
            referral_log_id: log.id
          }.as_json
        )
      end
    end

    context 'log is for a deactivated link' do
      before { link.deactivate }

      it 'does not create any internal adjustments' do
        expect { subject.process }.to_not(change { InternalAdjustment.count })
      end

      it 'marks the referral log as processed' do
        expect { subject.process }.to(
          change { log.processed_at }.from(nil).to(a_kind_of(Time))
        )
      end
    end

    context 'log is not valid' do
      before { log.invalidate(reason: 'Anna said so') }

      it 'does not create any internal adjustments' do
        expect { subject.process }.to_not(change { InternalAdjustment.count })
      end

      it 'marks the referral log as processed' do
        expect { subject.process }.to(
          change { log.processed_at }.from(nil).to(a_kind_of(Time))
        )
      end
    end

    context 'referrer has maxed out their payout this month' do
      let!(:referral_payouts) do
        create_list(
          :internal_adjustment,
          4,
          amount_in_cents: 25_00,
          to: referrer_account,
          code: described_class::REFERRER_CODE,
          processing_completed_at: 29.days.ago
        )
      end

      it 'does not create an internal adjustment for the referrer' do
        expect { subject.process }.to_not(
          change { InternalAdjustment.where(to: referrer.accounts).count }
        )
      end

      it 'records that the payout was canceled and why' do
        subject.process

        expect(log.reload).to have_attributes(
          processed_at: a_kind_of(Time),
          actual_referrer_payout_in_cents: 0,
          referrer_payout_cap_utilization: 100_00,
          referrer_payout_code: ReferralLog::MAXED_OUT_STATUS,
          referred_payout_in_cents: 10_00,
          referred_payout_code: ReferralLog::EARNED_STATUS,
          payout_cancellation_reason: "You've maxed out on your referrals."
        )
      end

      it 'creates an internal adjustment for the referred user' do
        expect { subject.process }.to (
          change { InternalAdjustment.where(to: referred.accounts).count }.by(1)
        )

        expect(
          InternalAdjustment.find_by(to: referred.accounts)
        ).to have_attributes(
          creator: Admin.system_account,
          code: described_class::REFERRED_CODE,
          to: referred_account,
          from: fees_account,
          amount_in_cents: 10_00,
          source: log,
          idempotency_key: "referral_conversion_referred_#{log.id}"
        )
      end

      it 'marks the referral log as processed' do
        expect { subject.process }.to(
          change { log.processed_at }.from(nil).to(a_kind_of(Time))
        )
      end
    end

    context 'referrer has qualifies for a partial payout' do
      let!(:referral_payouts) do
        create_list(
          :internal_adjustment,
          1,
          amount_in_cents: 95_00,
          to: referrer_account,
          code: described_class::REFERRER_CODE,
          processing_completed_at: 29.days.ago
        )
      end

      it 'creates an internal adjustment for the referrer' do
        expect { subject.process }.to (
          change { InternalAdjustment.where(to: referrer.accounts).count }.by(1)
        )

        expect(
          InternalAdjustment.where(to: referrer.accounts).last
        ).to have_attributes(
          creator: Admin.system_account,
          code: described_class::REFERRER_CODE,
          to: referrer_account,
          from: fees_account,
          amount_in_cents: 5_00,
          source: log,
          idempotency_key: "referral_conversion_referrer_#{log.id}"
        )
      end

      it 'records that the payout was partial and what it was' do
        subject.process

        expect(log.reload).to have_attributes(
          processed_at: a_kind_of(Time),
          actual_referrer_payout_in_cents: 5_00,
          referrer_payout_cap_utilization: 100_00,
          referrer_payout_code: ReferralLog::PARTIAL_STATUS,
          referred_payout_in_cents: 10_00,
          referred_payout_code: ReferralLog::EARNED_STATUS
        )
      end

      it 'creates an internal adjustment for the referred user' do
        expect { subject.process }.to (
          change { InternalAdjustment.where(to: referred.accounts).count }.by(1)
        )

        expect(
          InternalAdjustment.find_by(to: referred.accounts)
        ).to have_attributes(
          creator: Admin.system_account,
          code: described_class::REFERRED_CODE,
          to: referred_account,
          from: fees_account,
          amount_in_cents: 10_00,
          source: log,
          idempotency_key: "referral_conversion_referred_#{log.id}"
        )
      end

      it 'marks the referral log as processed' do
        expect { subject.process }.to(
          change { log.processed_at }.from(nil).to(a_kind_of(Time))
        )
      end
    end
  end
end
