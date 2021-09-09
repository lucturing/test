require 'rails_helper'

RSpec.describe Cards::Issuer, :include_vault_client do
  let!(:virtual_card_product) { create(:card_product, modality: 'virtual') }
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:owner_id) { 'abc123' }
  let(:card_issue_record) do
    create :card_issue_record,
           account: account,
           user: user,
           card_product: virtual_card_product
  end

  let(:subject) { described_class.new(card_issue_record: card_issue_record) }

  describe '#process' do
    it 'returns false without a card issue record' do
      expect(described_class.new(card_issue_record: nil).process).to be false
    end

    context 'with an owner ID' do
      before do
        user.account_ownerships.each do |ao|
          ao.update!(tp_owner_id: SecureRandom.hex)
        end
      end

      it 'creates a notification on success' do
        expect { subject.process }.to change {
          ActivityEvent.where(event: Activity::Accounts::CardOnItsWay::EVENT)
            .count
        }.by(1)
      end

      context 'notifications are skipped' do
        let(:card_issue_record) do
          create :card_issue_record,
                 account: account,
                 user: user,
                 card_product: virtual_card_product,
                 skip_notifications: true
        end

        it 'does not create a notification on success' do
          expect { subject.process }.to_not change { ActivityEvent.count }
        end
      end
    end

    pending
  end
end
