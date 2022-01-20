require 'rails_helper'

RSpec.describe Transfers::AchServiceDeriver do
  describe '#derive' do
    let(:from_type) { Counterparty.name }
    let(:from_id) { cp.id }
    let(:user) { create :user, :with_account }
    let(:cp) { create :counterparty, creator: user }
    let(:requested_service) { Transfer::DEFAULT_SERVICE }

    subject do
      described_class.new(
        from_type: from_type,
        from_id: from_id,
        user: user,
        requested_service: requested_service
      )
    end

    context 'with a from_type of Account' do
      let(:from_type) { Account.name }

      it 'returns whatever service is requested' do
        expect(subject.derive).to eq requested_service
      end
    end

    context 'with a from_type of Goal' do
      let(:from_type) { Goal.name }

      it 'returns whatever service is requested' do
        expect(subject.derive).to eq requested_service
      end
    end

    context 'for incoming transfers from a counterparty' do
      it 'returns sameday service' do
        expect(subject.derive).to eq Transfer::SAMEDAY_SERVICE
      end

      context 'counterparty is One' do
        before { cp.update!(plaid_institution_id: described_class::ONE_INS_ID) }

        it 'returns standard service' do
          expect(subject.derive).to eq Transfer::DEFAULT_SERVICE
        end
      end

      context 'incoming transfer(s) already exist' do
        let!(:preexisting) do
          create :transfer, creator: user, from: cp, to: user.accounts.last
        end

        it 'returns standard service' do
          expect(subject.derive).to eq Transfer::DEFAULT_SERVICE
        end
      end
    end
  end
end
