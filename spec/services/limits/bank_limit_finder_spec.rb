require 'rails_helper'

RSpec.describe Limits::BankLimitFinder do
  let(:bank) { create(:bank) }
  let(:account) { create(:account, bank: bank, risk_score: risk_score) }
  let(:card) { create(:card, :physical, account: account) }
  let(:virtual_card) { create(:card, :virtual, account: account) }
  let(:user) { account.users.first }
  let(:date) { Date.current.strftime('%m/%d/%Y') }

  let(:subject) do
    described_class.amount_for(
      obj: limited_object,
      limit_type: limit_type,
      period: period
    )
  end

  describe '.amount_for' do
    let(:limited_object) { account }
    let(:limit_type) { 'ach_credit' }
    let(:risk_score) { 'standard' }
    let(:period) { 'day' }

    it 'returns the amount in cents of the banks limit' do
      expect(subject).to eq bank.standard_day_ach_credit_limit
    end

    context 'physical_card limit' do
      let(:limit_type) { 'physical_card' }
      let(:limited_object) { card }

      it 'returns the amount in cents of the banks limit' do
        expect(subject).to eq bank.standard_day_physical_card_limit
      end

      context 'account is vip' do
        before do
          account.update(first_direct_deposit_at: 1.month.ago)
          allow_any_instance_of(Account).to receive(:is_vip?).and_return true
        end

        it 'returns the vip limit from the bank' do
          expect(subject).to eq bank.vip_day_virtual_card_limit
        end
      end
    end

    context 'virtual_card limit' do
      let(:limit_type) { 'virtual_card' }
      let(:limited_object) { virtual_card }

      it 'returns the overridden limit' do
        expect(
          subject
        ).to eq Limits::Overrides::VirtualCard::INITIAL_VIRTUAL_CARD_LIMIT
      end

      context 'account has a direct deposit' do
        before { account.update(first_direct_deposit_at: Time.current) }
        it 'returns the amount in cents of the banks limit' do
          expect(subject).to eq bank.standard_day_virtual_card_limit
        end
      end

      context 'account is vip' do
        before do
          account.update(first_direct_deposit_at: 1.month.ago)
          allow_any_instance_of(Account).to receive(:is_vip?).and_return true
        end

        it 'returns the vip limit from the bank' do
          expect(subject).to eq bank.vip_day_virtual_card_limit
        end
      end

      context 'account funded today' do
        before { account.update(initially_funded_at: Time.current) }
        it 'returns the overridden limit' do
          expect(
            subject
          ).to eq Limits::Overrides::VirtualCard::INITIAL_VIRTUAL_CARD_LIMIT
        end
      end

      context 'account funded with dirdep 24+ hours ago' do
        before { account.update(first_direct_deposit_at: 25.hours.ago) }

        it 'returns the amount in cents of the banks limit' do
          expect(subject).to eq bank.standard_day_virtual_card_limit
        end
      end
    end

    context 'nonexistent limit' do
      let(:limit_type) { 'stress' }

      it 'raises an error' do
        expect { subject }.to raise_error(
          Limits::BankLimitFinder::LimitNotFoundError,
          "Bank ##{bank.id} does not define standard_day_stress_limit"
        )
      end
    end
  end
end
