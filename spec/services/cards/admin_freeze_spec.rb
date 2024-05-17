require 'rails_helper'

RSpec.describe Cards::AdminFreeze, :include_vault_client do
  let(:admin) { create(:admin) }

  subject { described_class.new(card: card, admin: admin) }

  describe '#apply' do
    context 'with an active, unfrozen card' do
      let(:card) { create(:card, status: Card::ACTIVE) }

      it 'applies an admin freeze to the card' do
        expect { subject.apply }.to change { card.reload.admin_frozen? }
          .from(false)
          .to(true)
      end

      it 'suspends the card' do
        expect { subject.apply }.to change { card.reload.status }
          .from(Card::ACTIVE)
          .to(Card::SUSPENDED)
      end

      context 'with an error during the freeze' do
        before do
          allow(vault_client.card_api).to receive(:update).and_return(
            build(
              :api_response,
              status: 500,
              body: {
                error: 'Internal Server Error',
                message: 'Something went wrong'
              }
            )
          )
        end

        it 'does not apply the admin freeze' do
          expect { subject.apply }.not_to change { card.reload.admin_frozen? }
        end

        it 'does not suspend the card' do
          expect { subject.apply }.not_to change { card.reload.status }
        end

        it 'makes error messages available to the caller' do
          subject.apply
          expect(subject.errors).to eq(
            [{ status: 'Status could not be changed. Please try again later.' }]
          )
        end
      end
    end

    context 'with a suspended, unfrozen card' do
      let(:card) { create(:card, status: Card::SUSPENDED) }

      it 'applies an admin freeze to the card', :aggregate_failures do
        expect { subject.apply }.to change { card.reload.admin_frozen? }
          .from(false)
          .to(true)
        expect(subject.errors).to be_empty
      end

      it 'does not modify card status' do
        expect { subject.apply }.not_to change { card.reload.status }
      end
    end

    context 'with a terminated card' do
      let(:card) { create(:card, status: Card::TERMINATED) }

      it 'does not apply an admin freeze to the card' do
        expect { subject.apply }.not_to change { card.reload.admin_frozen? }
      end

      it 'makes error messages available to the caller' do
        subject.apply
        expect(subject.errors).to eq(
          [{ admin_freeze: 'Cannot modify admin freeze on a terminated card' }]
        )
      end
    end
  end

  describe '#defrost' do
    context 'with an active, unfrozen card' do
      let(:card) { create(:card, status: Card::ACTIVE) }

      it 'does not update the card' do
        expect { subject.defrost }.not_to change { card.reload.attributes }
      end
    end

    context 'with a suspended, frozen card' do
      let(:card) { create(:card, status: Card::SUSPENDED, admin_frozen: true) }

      it 'removes the admin freeze from the card' do
        expect { subject.defrost }.to change { card.reload.admin_frozen? }
          .from(true)
          .to(false)
      end

      it 'reactivates the card' do
        expect { subject.defrost }.to change { card.reload.status }
          .from(Card::SUSPENDED)
          .to(Card::ACTIVE)
      end

      context 'with an error during the defrosting' do
        let(:card_update_response) do
          build :api_response,
                body: {
                  error: 'Internal Server Error',
                  message: 'Something went wrong'
                }
        end
        before do
          allow(vault_client.card_api).to receive(:update).and_return(
            card_update_response
          )
        end

        it 'does not roll back the admin freeze' do
          expect { subject.defrost }.not_to change { card.reload.admin_frozen? }
        end

        it 'does not reactivate the card' do
          expect { subject.defrost }.not_to change { card.reload.status }
        end

        it 'makes error messages available to the caller' do
          subject.defrost
          expect(subject.errors).to eq(
            [{ status: 'Status could not be changed. Please try again later.' }]
          )
        end
      end
    end

    context 'with a terminated card' do
      let(:card) { create(:card, status: Card::TERMINATED) }
      it 'does not update the card' do
        expect { subject.defrost }.not_to change { card.reload.attributes }
      end

      it 'makes error messages available to the caller' do
        subject.defrost
        expect(subject.errors).to eq(
          [{ admin_freeze: 'Cannot modify admin freeze on a terminated card' }]
        )
      end
    end
  end
end
