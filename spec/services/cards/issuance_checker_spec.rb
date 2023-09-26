require 'rails_helper'

RSpec.describe Cards::IssuanceChecker do
  let(:account) { create(:account, include_tp_owner_ids: true) }
  let(:user) { account.users.first }
  let(:card_product) { create(:card_product, modality: 'virtual') }

  subject do
    described_class.new(
      user: user,
      account: account,
      card_product: card_product
    )
  end

  before do
    allow_any_instance_of(User).to receive(:team_member?).and_return(false)
  end

  describe '#allowed?' do
    context 'when the account is not allowed to issue virtual cards' do
      before { account.bank_features.find_by(name: :virtual_cards).disable! }

      it 'returns false and sets an error' do
        expect(subject.allowed?).to eq false
        expect(subject.errors).to eq [
             { account: 'Virtual cards are not allowed for this account.' }
           ]
      end
    end

    context 'with a non-standard card template' do
      subject do
        described_class.new(
          user: user,
          account: account,
          card_product: card_product,
          template: Card.templates[:single_use]
        )
      end

      context 'user is not a zeta plus subscriber' do
        it 'returns false and sets an error' do
          expect(subject.allowed?).to eq false
          expect(subject.errors).to eq [
               {
                 account:
                   'You must be a Zeta Plus subscriber to issue a non-standard card.'
               }
             ]
        end

        context 'skip_subscriber_check is true' do
          subject do
            described_class.new(
              user: user,
              account: account,
              card_product: card_product,
              template: Card.templates[:single_use],
              skip_subscriber_check: true
            )
          end

          it 'returns true' do
            expect(subject.allowed?).to eq true
            expect(subject.errors).to eq []
          end
        end
      end

      context 'user is a zeta plus subscriber' do
        let!(:subscription) do
          create(
            :subscription,
            :active,
            subscriber: create(:household, teams: [account.team])
          )
        end

        it 'returns true' do
          expect(subject.allowed?).to eq true
          expect(subject.errors).to eq []
        end
      end
    end
  end
end
