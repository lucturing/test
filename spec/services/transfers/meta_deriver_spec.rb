require 'rails_helper'

RSpec.describe Transfers::MetaDeriver do
  describe '#derive' do
    let(:account) { create(:account) }
    let(:from_type) { Counterparty.name }
    let(:from_id) { cp.id }
    let(:user) { account.users.first }
    let(:cp) { create :counterparty, creator: user }
    let(:requested_service) { Transfer::DEFAULT_SERVICE }

    subject do
      described_class.new(
        from_type: from_type,
        from_id: from_id,
        user: user,
        requested_service: requested_service,
        account: account
      )
    end

    describe '#require_balance_check' do
      it 'returns true if there isnt an existing ach_debit' do
        expect(subject.require_balance_check).to eq true
      end

      it 'returns false if there has been an existing ach debit transfer' do
        create :transfer,
               creator: user,
               from: cp,
               to: account,
               service: Transfer::DEFAULT_SERVICE,
               status: 'sent'
        expect(subject.require_balance_check).to eq false
      end

      it 'returns false if the account is ach trusted' do
        expect(account).to receive(:ach_trusted_at?).and_return true
        expect(subject.require_balance_check).to eq false
      end
    end

    describe '#derived_service' do
      context 'with a from_type of Account' do
        let(:from_type) { Account.name }

        it 'returns whatever service is requested' do
          expect(subject.derived_service).to eq requested_service
        end
      end

      context 'with a from_type of Goal' do
        let(:from_type) { Goal.name }

        it 'returns whatever service is requested' do
          expect(subject.derived_service).to eq requested_service
        end
      end

      context 'for incoming transfers from a counterparty' do
        it 'returns sameday service' do
          expect(subject.derived_service).to eq Transfer::SAMEDAY_SERVICE
        end

        context 'counterparty is One' do
          before do
            cp.update!(plaid_institution_id: described_class::ONE_INS_ID)
          end

          it 'returns standard service' do
            expect(subject.derived_service).to eq Transfer::DEFAULT_SERVICE
          end
        end

        context 'incoming transfer(s) already exist' do
          let!(:preexisting) do
            create :transfer, creator: user, from: cp, to: account
          end

          it 'returns standard service' do
            expect(subject.derived_service).to eq Transfer::DEFAULT_SERVICE
          end

          context 'for a vip account' do
            before { allow(account).to receive(:is_vip?).and_return true }

            it 'returns sameday' do
              expect(subject.derived_service).to eq Transfer::SAMEDAY_SERVICE
            end
          end
        end
      end
    end
  end
end
