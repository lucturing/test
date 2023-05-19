require 'rails_helper'

RSpec.describe Cards::Issuer, :include_vault_client do
  let!(:virtual_card_product) { create(:card_product, modality: 'virtual') }
  let!(:physical_card_product) { create(:card_product, modality: 'physical') }
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:owner_id) { 'abc123' }
  let(:cir) do
    create :card_issue_record,
           account: account,
           user: user,
           card_product: physical_card_product
  end

  let(:subject) { described_class.new(card_issue_record: cir) }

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
        let(:cir) do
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

  describe '#create_card' do
    let(:data) do
      OpenStruct.new(
        id: 'card_123',
        last4: '0123',
        pin_is_set: false,
        status: 'unactivated',
        fulfillment: {
          'status' => 'ordered'
        }
      )
    end

    it 'returns the existing card if one exists' do
      create(:card, tp_id: data.id)
      expect { subject.create_card(OpenStruct.new(id: data.id)) }.to_not change(
                      Card,
                      :count
                    )
    end

    it 'creates a new card as expected' do
      user.update(first_name: 'Dave')
      card = subject.create_card(data)
      expect(card.tp_id).to eq data.id
      expect(card.user).to eq cir.user
      expect(card.account).to eq cir.account
      expect(card.bank_client).to eq account.bank_client
      expect(card.fulfillment_status).to eq 'ordered'
      expect(card.last_four).to eq '0123'
      expect(card.pin_is_set).to eq false
      expect(card.status).to eq 'unactivated'
      expect(card.card_product).to eq cir.card_product
      expect(card.modality).to eq 'physical'
      expect(card.name).to eq "Dave's physical card 1"
    end

    context 'for a virtual card' do
      let(:cir) do
        create :card_issue_record,
               account: account,
               user: user,
               card_product: virtual_card_product
      end

      it 'creates the card and activates it' do
        user.update(first_name: 'Dave')
        card = subject.create_card(data)
        expect(card.tp_id).to eq data.id
        expect(card.user).to eq cir.user
        expect(card.account).to eq cir.account
        expect(card.bank_client).to eq account.bank_client
        expect(card.fulfillment_status).to eq 'ordered'
        expect(card.last_four).to eq '0123'
        expect(card.pin_is_set).to eq false
        expect(card.status).to eq 'active'
        expect(card.card_product).to eq cir.card_product
        expect(card.modality).to eq 'virtual'
        expect(card.name).to eq "Dave's virtual card 1"
      end
    end

    it 'updates the card issue record' do
      expect { subject.create_card(data) }.to change(cir, :card_id)
        .from(nil)
        .to(Integer)
    end

    it 'enrolls the card in HT' do
      ht = HiddenTemple::Card.new(card: nil)
      expect(ht).to receive(:upsert)
      expect(HiddenTemple::Card).to receive(:new).and_return ht
      subject.create_card(data)
    end

    context 'jobs' do
      include ActiveJob::TestHelper

      it 'queues up limit syncs' do
        expect { subject.create_card(data) }.to have_enqueued_job(
          Limits::SyncJob
        ).at_least(:once)
      end
      after do
        clear_enqueued_jobs
        clear_performed_jobs
      end
    end
  end
end
