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
    end

    context 'with a suspended, unfrozen card' do
      let(:card) { create(:card, status: Card::SUSPENDED) }

      it 'applies an admin freeze to the card' do
        expect { subject.apply }.to change { card.reload.admin_frozen? }
          .from(false)
          .to(true)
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

  describe '#release' do
    context 'with an active, unfrozen card' do
      let(:card) { create(:card, status: Card::ACTIVE) }

      it 'does not update the card' do
        expect { subject.release }.not_to change { card.reload.attributes }
      end
    end

    context 'with a suspended, frozen card' do
      let(:card) { create(:card, status: Card::SUSPENDED, admin_frozen: true) }

      it 'removes the admin freeze from the card' do
        expect { subject.release }.to change { card.reload.admin_frozen? }
          .from(true)
          .to(false)
      end

      it 'reactivates the card' do
        expect { subject.release }.to change { card.reload.status }
          .from(Card::SUSPENDED)
          .to(Card::ACTIVE)
      end
    end

    context 'with a terminated card' do
      let(:card) { create(:card, status: Card::TERMINATED) }
      it 'does not update the card' do
        expect { subject.release }.not_to change { card.reload.attributes }
      end

      it 'makes error messages available to the caller' do
        subject.release
        expect(subject.errors).to eq(
          [{ admin_freeze: 'Cannot modify admin freeze on a terminated card' }]
        )
      end
    end
  end
end
