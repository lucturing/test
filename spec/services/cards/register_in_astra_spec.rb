require 'rails_helper'

RSpec.describe Cards::RegisterInAstra, :include_vault_client do
  let(:user) { create(:user, :with_profile) }
  let(:account) { create(:account, owners: [user]) }
  let(:subject) { described_class.new(card: card) }

  before do
    allow(TokenId::CardData).to receive(:tokenize).and_return(
      instance_double(
        TokenId::CardData,
        tokenized_pan: 'tkn_pan_123',
        tokenized_cvv: 'tokn_cvv_456'
      )
    )
  end

  context 'with an active card' do
    let!(:card) do
      create(
        :card,
        account: account,
        user: user,
        status: 'active',
        tp_id: 'abc123',
        bank_client: 'fbo'
      )
    end

    context 'no internal counterparty exists' do
      context 'user has authorized Astra' do
        before do
          user.update!(
            astra_id: '123',
            astra_access_token: '456',
            astra_access_token_expires_at: 1.day.from_now
          )
        end
        it 'creates the internal counterparty', :aggregate_failures do
          expect { subject.process }.to change { Counterparty.count }.by(1)
          expect(subject.errors).to be_empty
          expect(card.reload.internal_counterparty).to have_attributes(
            astra_id: a_valid_uuid,
            name: 'Visa 7890',
            account_type: 'debit',
            mask: '7890',
            tokenized_card_number: 'tkn_pan_123',
            tokenized_card_security_code: 'tokn_cvv_456'
          )
        end
      end

      context 'user has not authorized Astra' do
        it 'does not create the internal counterparty' do
          expect { subject.process }.not_to change { Counterparty.count }
          expect(subject.errors).to eq(
            [{ message: 'User has not authorized with Astra' }]
          )
        end
      end
    end

    context 'internal counterparty already exists' do
      let!(:counterparty) do
        create(
          :counterparty,
          astra_id: '123',
          creator: user,
          context: 'internal',
          name: 'Visa 7890',
          mask: '7890',
          tokenized_card_number: 'tkn_pan_123',
          tokenized_card_security_code: 'tokn_cvv_456'
        ).tap { |cp| card.update!(internal_counterparty: cp) }
      end

      it 'does not create a new internal counterparty' do
        expect { subject.process }.not_to change { Counterparty.count }
        expect(subject.errors).to be_empty
      end

      context 'when the internal counterparty is not registered in Astra' do
        before { counterparty.update!(astra_id: nil) }
        it 'populates an error' do
          expect { subject.process }.not_to change { Counterparty.count }
          expect(subject.errors).to eq(
            [{ internal_counterparty: 'Internal counterparty has no Astra ID' }]
          )
        end
      end
    end

    context 'error tokenizing card data' do
      before do
        allow(TokenId::CardData).to receive(:tokenize).and_raise(
          TokenId::CardData::TokenIdError,
          'Failed to tokenize'
        )
      end

      it 'does not create the internal counterparty' do
        expect { subject.process }.not_to change { Counterparty.count }
        expect(subject.errors).to eq(
          [{ message: 'Unable to register account for instant transfers' }]
        )
      end
    end
  end
end
