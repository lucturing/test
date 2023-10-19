require 'rails_helper'

RSpec.describe Tiers::Vip do
  let(:user) { create(:user) }
  let!(:account) { create(:account, owners: [user], default_interest_rate: 0) }
  let(:subject) { described_class.new(account: account) }

  describe '#enable_if_qualifies' do
    context 'for neither qualification' do
      it 'does nothing' do
        account.bank_features.update_all(activated_at: nil)
        subject.enable_if_qualifies

        Tiers::Vip::FEATURES.each do |feature|
          expect(
            account.bank_features.find_by(name: feature).active?
          ).to eq false
        end
        expect(subject.current_snapshot).to have_attributes(
          {
            dd_payroll: nil,
            dd_payroll_set_at: nil,
            is_vip: false,
            interest_rate: 0.0,
            avg_daily_balance_enabled: false,
            avg_daily_balance_enabled_at: nil
          }
        )
        expect(subject.next_snapshot).to have_attributes(
          {
            dd_payroll: nil,
            dd_payroll_set_at: nil,
            is_vip: false,
            interest_rate: 0.0,
            avg_daily_balance_enabled: false,
            avg_daily_balance_enabled_at: nil
          }
        )
      end
    end

    context 'for DD tier only' do
      it 'enables if it qualifies' do
        Timecop.freeze do
          expect(subject).to receive(:qualifies_for_direct_deposit)
            .at_least(1)
            .times.and_return true
          refer = Referrals::Vip.new(user: user, team: account.team)
          expect(refer).to receive(:enable)
          expect(Referrals::Vip).to receive(:new).with(
            user: user,
            team: account.team
          ).and_return refer
          expect(account).to receive(:update_card_limits)

          subject.enable_if_qualifies

          Tiers::Vip::FEATURES.each do |feature|
            expect(
              account.bank_features.find_by(name: feature).active?
            ).to eq true
          end

          expect(subject.previous_snapshot).to have_attributes(
            {
              dd_payroll: nil,
              dd_payroll_set_at: nil,
              is_vip: false,
              interest_rate: 0.0,
              avg_daily_balance_enabled: false,
              avg_daily_balance_enabled_at: nil
            }
          )
          expect(subject.current_snapshot).to have_attributes(
            {
              dd_payroll: nil,
              dd_payroll_set_at: nil,
              is_vip: true,
              interest_rate: 0.0,
              avg_daily_balance_enabled: false,
              avg_daily_balance_enabled_at: nil
            }
          )
          expect(subject.next_snapshot).to have_attributes(
            {
              dd_payroll: true,
              dd_payroll_set_at: Time.current,
              is_vip: true,
              interest_rate: Account::DD_TIER_INTEREST_RATE,
              avg_daily_balance_enabled: false,
              avg_daily_balance_enabled_at: nil
            }
          )

          expect(
            user.activity_events.last.event
          ).to eq Activity::Vip::Enabled::EVENT
          expect(user.activity_events.last.meta).to eq(
            {
              'team_id' => account.team.id,
              'tran_id' => nil,
              'account_id' => account.id,
              'avg_balance_qualified' => false
            }
          )
        end
      end
    end

    context 'for avg balance only' do
      it 'enables if it qualifies' do
        Timecop.freeze do
          expect(subject).to receive(:qualifies_for_avg_balance)
            .at_least(1)
            .times.and_return true
          refer = Referrals::Vip.new(user: user, team: account.team)
          expect(refer).to receive(:enable)
          expect(Referrals::Vip).to receive(:new).with(
            user: user,
            team: account.team
          ).and_return refer
          expect(account).to receive(:update_card_limits)

          subject.enable_if_qualifies
          Tiers::Vip::FEATURES.each do |feature|
            expect(
              account.bank_features.find_by(name: feature).active?
            ).to eq true
          end
          expect(subject.current_snapshot).to have_attributes(
            {
              dd_payroll: nil,
              dd_payroll_set_at: nil,
              is_vip: true,
              interest_rate: Account::DD_TIER_INTEREST_RATE,
              avg_daily_balance_enabled: true
            }
          )
          expect(
            subject.current_snapshot.avg_daily_balance_enabled_at
          ).to_not eq nil
          expect(subject.next_snapshot).to have_attributes(
            {
              dd_payroll: nil,
              dd_payroll_set_at: nil,
              is_vip: false,
              interest_rate: 0.0,
              avg_daily_balance_enabled: false,
              avg_daily_balance_enabled_at: nil
            }
          )
          expect(
            user.activity_events.last.event
          ).to eq Activity::Vip::Enabled::EVENT
          expect(user.activity_events.last.meta).to eq(
            {
              'team_id' => account.team.id,
              'tran_id' => nil,
              'account_id' => account.id,
              'avg_balance_qualified' => true
            }
          )
        end
      end
    end

    context 'disable' do
      before { account.update(first_direct_deposit_at: Time.current) }

      it 'disables vip things' do
        refer = Referrals::Vip.new(user: user, team: account.team)
        expect(account).to receive(:update_card_limits)
        expect(refer).to receive(:disable)
        expect(Referrals::Vip).to receive(:new).with(
          user: user,
          team: account.team
        ).and_return refer

        subject.disable

        Tiers::Vip::FEATURES.each do |feature|
          expect(
            account.reload.bank_features.find_by(name: feature).active?
          ).to eq false
        end
        expect(
          user.activity_events.last.event
        ).to eq Activity::Vip::Disabled::EVENT
        expect(user.activity_events.last.meta).to eq(
          { 'team_id' => account.team.id, 'account_id' => account.id }
        )
      end

      context 'and cards exist with user limit overrides' do
        let!(:card) do
          create(:card, user: user, account: account, modality: 'virtual')
        end

        let(:bank_max) { account.bank.standard_day_virtual_card_limit }

        it 'unsets user overrides for cards where the limit is above the minimum limit' do
          card.limit_restrictions.first.update(
            amount_in_cents: bank_max + 20_00,
            user_set_limit_at: Time.current
          )
          subject.disable
          expect(
            card.reload.limit_restrictions.first.user_set_limit_at
          ).to eq nil
          expect(card.limit_restrictions.first.amount_in_cents).to eq bank_max
        end
      end
    end
  end
end
