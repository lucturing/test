require 'rails_helper'

RSpec.describe Transfers::LimitTypeDeriver do
  let(:account) { create(:account) }
  let(:fbo_account) { create(:account) }
  let(:miser_account) { create(:account, :miser, owners: account.users) }
  let(:user) { account.users.first }
  let(:counterparty) do
    create(:counterparty, creator: user, name: 'Bank of Kev')
  end
  let(:goal) do
    create(:goal, creator: user, account: account, nickname: 'Mattress Fund')
  end

  describe '#new' do
    it 'requires a transfer' do
      expect { described_class.new }.to raise_error ArgumentError
    end
  end

  describe '.which_for' do
    it 'requires a transfer' do
      expect { described_class.which_for }.to raise_error ArgumentError
    end

    context 'ach_debit' do
      let(:transfer) do
        build(
          :transfer,
          creator: user,
          from: counterparty,
          to: goal,
          amount_in_cents: 50_000
        )
      end

      let(:determination) { described_class.which_for(transfer) }

      it 'returns the correct determination' do
        expect(determination).to eq 'ach_debit'
      end
    end

    context 'ach_credit' do
      let(:transfer) do
        build(
          :transfer,
          creator: user,
          from: goal,
          to: counterparty,
          amount_in_cents: 50_000
        )
      end

      let(:determination) { described_class.which_for(transfer) }

      it 'returns the correct determination' do
        expect(determination).to eq 'ach_credit'
      end
    end

    context 'wire' do
      let(:transfer) do
        build(
          :transfer,
          creator: user,
          from: account,
          to: counterparty,
          amount_in_cents: 50_000
        )
      end

      before { counterparty.update(payment_method: 'wire') }

      let(:determination) { described_class.which_for(transfer) }

      it 'returns the correct determination' do
        expect(determination).to eq 'wire'
      end
    end

    context 'Zeta ACH' do
      let(:transfer) do
        create(
          :transfer,
          creator: user,
          from: miser_account,
          to: account,
          amount_in_cents: 50_000
        )
      end

      let(:determination) { described_class.which_for(transfer) }

      it 'returns the correct determination' do
        expect(determination).to eq 'zeta_ach'
      end
    end

    context 'external book' do
      let(:transfer) do
        create(
          :transfer,
          creator: user,
          from: account,
          to: fbo_account,
          amount_in_cents: 50_000
        )
      end

      let(:determination) { described_class.which_for(transfer) }

      it 'returns the correct determination' do
        expect(determination).to eq 'book'
      end
    end

    context 'zeta pay' do
      let!(:indie_account) do
        create(
          :account,
          :individual,
          :zeta_pay_eligible,
          owners: [user.partners.first]
        )
      end
      let(:transfer) do
        create(
          :transfer,
          creator: user,
          from: account,
          to: indie_account,
          amount_in_cents: 50_00,
          context: 'paysomeone'
        )
      end

      let(:determination) { described_class.which_for(transfer) }

      it 'returns the correct determination' do
        expect(determination).to eq 'zeta_pay'
      end
    end

    context 'internal book' do
      let(:transfer) do
        create(
          :transfer,
          creator: user,
          from: account,
          to: goal,
          amount_in_cents: 50_000
        )
      end

      let(:determination) { described_class.which_for(transfer) }

      it 'returns the correct determination' do
        expect(determination).to eq 'zeta_book'
      end
    end
  end
end
