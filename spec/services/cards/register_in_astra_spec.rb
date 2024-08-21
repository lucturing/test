require 'rails_helper'

RSpec.describe Cards::RegisterInAstra, :include_vault_client do
  let(:user) { create(:user, :with_profile) }
  let(:account) { create(:account, owners: [user]) }
  let(:subject) { described_class.new(card:) }

  context 'with an active card' do
    let!(:card) do
      create(
        :card,
        account:,
        user:,
        status: 'active',
        tp_id: 'abc123',
        bank_client: 'fbo'
      )
    end

    before do
      allow(card).to receive(:tokenized_card_data).at_least(1).times.and_return(OpenStruct.new(
                                                                                  pan: 'abc_1234', cvv: 'abc_123'
                                                                                ))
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
        it 'creates the internal counterparty' do
          expect { subject.process }.to change { Counterparty.count }.by(1)
          expect(subject.errors).to be_empty
          expect(card.reload.internal_counterparty).to have_attributes(
            astra_id: a_valid_uuid,
            name: 'Visa 7890',
            account_type: 'debit',
            mask: '7890'
          )
        end
      end

      context 'user has not authorized Astra' do
        it 'does not create the internal counterparty' do
          expect { subject.process }.not_to(change { Counterparty.count })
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
          mask: '7890'
        ).tap { |cp| card.update!(internal_counterparty: cp) }
      end

      it 'does not create a new internal counterparty' do
        expect { subject.process }.not_to(change { Counterparty.count })
        expect(subject.errors).to be_empty
      end

      context 'when the internal counterparty is not registered in Astra' do
        before { counterparty.update!(astra_id: nil) }
        it 'populates an error' do
          expect { subject.process }.not_to(change { Counterparty.count })
          expect(subject.errors).to eq(
            [{ internal_counterparty: 'Internal counterparty has no Astra ID' }]
          )
        end
      end
    end
  end
end
