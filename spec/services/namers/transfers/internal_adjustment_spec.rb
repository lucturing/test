require 'rails_helper'

RSpec.describe Namers::Transfers::InternalAdjustment do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:internal_account) { create(:internal_account) }

  let(:subject) { described_class.new(transfer: xfer) }

  describe '#name' do
    context 'when we charge a fee' do
      let(:ia) do
        create(
          :internal_adjustment,
          from: account,
          to: internal_account,
          amount_in_cents: 25_00,
          code: code
        )
      end

      let(:xfer) do
        create(
          :transfer,
          from: account,
          to: internal_account,
          creator: user,
          amount_in_cents: 25_00,
          source: ia,
          root_adjustment: ia
        )
      end

      context 'other fee' do
        let(:code) { 'other' }

        it 'returns the correct name' do
          expect(subject.name).to eq 'Zeta Fee'
        end
      end

      context 'taxes+ fee' do
        let(:code) { 'premium_taxes_fee' }

        it 'returns the correct name' do
          expect(subject.name).to eq 'Taxes+'
        end
      end

      context 'wire fee' do
        let(:code) { Fee::WIRE_KEY }

        it 'returns the correct name' do
          expect(subject.name).to eq 'Zeta Wire Fee'
        end
      end

      context 'out of network fee' do
        let(:code) { Fee::OUT_OF_NETWORK_ATM_KEY }

        it 'returns the correct name' do
          expect(subject.name).to eq 'Out-of-network ATM Fee'
        end
      end

      context 'foreign out of network fee' do
        let(:code) { Fee::FOREIGN_OUT_OF_NETWORK_ATM_KEY }

        it 'returns the correct name' do
          expect(subject.name).to eq 'Out-of-network ATM Fee'
        end
      end

      context 'Foreign transaction' do
        let(:code) { Fee::FOREIGN_TRANSACTION_KEY }

        it 'returns the correct name' do
          expect(subject.name).to eq 'Foreign Transaction Fee'
        end
      end

      context 'Premium fees' do
        let(:code) { 'premium_fee' }

        it 'returns the correct name' do
          expect(subject.name).to eq 'Zeta+'
        end
      end

      context 'when we deposit funds' do
        let(:ia) do
          create(
            :internal_adjustment,
            from: internal_account,
            to: account,
            amount_in_cents: 25_00,
            code: code
          )
        end

        let(:xfer) do
          create(
            :transfer,
            from: internal_account,
            to: account,
            creator: user,
            amount_in_cents: 50_00,
            root_adjustment: ia
          )
        end

        context 'interest' do
          let(:code) { 'interest_disbursement' }

          it 'returns the correct name' do
            expect(
              subject.name
            ).to eq Namers::Transfers::InternalAdjustment::INTEREST_TX_NAME
          end

          it 'returns the correct name for vip subcode' do
            ia.update(subcode: 'vip')
            expect(
              subject.name
            ).to eq Namers::Transfers::InternalAdjustment::VIP_TX_NAME
          end
        end

        context 'wire fee return' do
          let(:code) { 'wire_return' }

          it 'returns the correct name' do
            expect(subject.name).to eq 'Zeta Wire Fee Return'
          end
        end

        context 'out of network atm fee' do
          let(:code) { 'out_of_network_atm_fee' }
          it 'returns the correct name' do
            expect(subject.name).to eq 'Out-of-network ATM Fee'
          end
        end

        context 'out of network atm fee' do
          let(:code) { 'out_of_network_atm_fee_return' }
          it 'returns the correct name' do
            expect(subject.name).to eq 'Out-of-network ATM Fee Return'
          end
        end

        context 'other' do
          let(:code) { 'other' }

          it 'returns the correct name' do
            expect(subject.name).to eq 'Zeta Deposit'
          end
        end
      end
    end
  end
end

# context 'referral (referred account)' do
#   let(:code) { Referrals::Payout::REFERRED_CODE }
#   let!(:log) { create :referral_log, referred_account: account }

#   before { ia.update(source: log) }

#   it 'returns the correct name' do
#     expect(
#       subject.name
#     ).to eq "Referral bonus from #{log.referral_link.owner.first_name}"
#   end
# end

# context 'referral (referrer account)' do
#   let(:code) { Referrals::Payout::REFERRER_CODE }
#   let!(:log) { create :referral_log, referred_account: create(:account) }

#   before { ia.update(source: log) }

#   it 'returns the correct name' do
#     expect(
#       subject.name
#     ).to eq "Referral bonus: #{log.referred_account.users.map(&:first_name).join(' & ')}"
#   end
# end
