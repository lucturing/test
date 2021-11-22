require 'rails_helper'

RSpec.describe Cards::IssuanceRecorder do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:owner_id) { 'abc123' }
  let!(:phy_card_product) { create(:card_product, modality: 'physical') }
  let!(:virtual_card_product) { create(:card_product, modality: 'virtual') }
  let(:subject) { described_class.new(account: account, user: user) }

  before do
    account.account_ownerships.find_by(user: user).update(tp_owner_id: 'abc123')
  end

  describe '#new' do
    it 'requires a user and an account' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end

    context 'miser' do
      let(:account) { create(:account, :miser) }

      it 'sets card product to nil for miser accounts' do
        expect(account.bank_client).to eq Vault::Client::TP_MISER_KEY
        expect(subject.card_product).to eq nil
      end
    end

    context 'fbo' do
      let(:account) { create(:account) }

      it 'sets card product to the physical card for fbo accounts where product isnt specified' do
        expect(subject.card_product).to eq phy_card_product
      end

      it 'sets card product to the one specified' do
        subj =
          described_class.new(
            account: account,
            user: user,
            card_product: virtual_card_product
          )
        expect(subj.card_product).to eq virtual_card_product
      end
    end
  end

  describe '#issuance_idempotency_key' do
    it 'raises an error if the owner id isnt present' do
      expect(user).to receive(:owner_id_for_account).and_return ''
      expect {
        subject.issuance_idempotency_key(count: 0)
      }.to raise_error MissingRequiredFieldError
    end

    context 'for miser' do
      let(:account) { create(:account, :miser) }

      it 'returns an encoded key as expected' do
        expect(user).to receive(:owner_id_for_account).and_return owner_id
        expect(subject.issuance_idempotency_key(count: 0)).to eq Base64
             .encode64('card-issuance-abc123-0')
      end
    end

    context 'for fbo' do
      it 'returns a key as expected' do
        expect(user).to receive(:owner_id_for_account).and_return owner_id
        expect(
          subject.issuance_idempotency_key(count: 0)
        ).to eq "card-issuance-#{phy_card_product.id}-abc123-0"
      end
    end
  end

  describe '#issue_first_card' do
    context 'when the user has an owner id stored' do
      let(:account) { create(:account, :miser) }

      it 'creates a card issue record with the appropriate idem key' do
        expect { subject.issue_first_card }.to change(CardIssueRecord, :count)
          .by(1)
        cir = CardIssueRecord.last
        expect(cir.user).to eq user
        expect(cir.account).to eq account
        expect(cir.idempotency_key).to eq Base64.encode64(
             'card-issuance-abc123-0'
           )
      end

      context 'user with existing physical card' do
        it 'does nothing if the user is already issued their first card' do
          expect { subject.issue_first_card }.to change(
            user.card_issue_records,
            :count
          ).by(1)
          expect { subject.issue_first_card }.to change(
            user.card_issue_records,
            :count
          ).by(0)
        end

        it 'issues a physical card if a virtual is already issued' do
          subj =
            described_class.new(
              account: account,
              user: user,
              card_product: virtual_card_product
            )
          expect { subj.issue_first_card }.to change(
            user.card_issue_records,
            :count
          ).by(1)
        end

        it 'allows a virtual card to be issued alongside a physical' do
          expect { subject.issue_first_card }.to change(
            user.card_issue_records,
            :count
          ).by(1)
          subj =
            described_class.new(
              account: account,
              user: user,
              card_product: virtual_card_product
            )
          expect { subj.issue_first_card }.to change(
            user.card_issue_records,
            :count
          ).by(1)
        end
      end

      it 'sets CIR#skip_notifications to false by default' do
        subject.issue_first_card
        expect(CardIssueRecord.last.skip_notifications).to be false
      end
      context 'notifications are skipped' do
        let(:subject) do
          described_class.new(
            account: account,
            user: user,
            skip_notifications: true
          )
        end

        it 'does not create an activity event' do
          subject.issue_first_card
          expect(subject.card_issue_record.skip_notifications).to be true
        end
      end
    end

    context 'when this runs before an owner id is set' do
      before { account.account_ownerships.update_all(tp_owner_id: nil) }

      it 'attempts to sync the owner ids' do
        sync = Users::OwnerSync.new(account: account, user: user)
        expect(sync).to receive(:process)
        expect(Users::OwnerSync).to receive(:new).with(
          account: account,
          user: user
        ).and_return sync
        subject.issue_first_card
      end

      it 'notifies SRE if it cant be syncd' do
        sync = Users::OwnerSync.new(account: account, user: user)
        expect(sync).to receive(:process)
        expect(Users::OwnerSync).to receive(:new).with(
          account: account,
          user: user
        ).and_return sync
        expect(Canary::Escalations::Sre).to receive(:notify).with(
          'Card Issuing Failed - missing owner_id',
          { user_id: user.id, account_id: account.id }
        )
        subject.issue_first_card
      end
    end
  end

  describe '#issue_new_card' do
    context 'physical cards' do
      let(:account) { create(:account) }

      it 'records an error if the user doesnt have an owner id and notifies slack' do
        account.account_ownerships.update_all(tp_owner_id: nil)
        expect(Canary::Escalations::Sre).to receive(:notify).with(
          'Card Issuing Failed - missing owner_id',
          { user_id: user.id, account_id: account.id }
        )
        expect(subject.issue_new_card).to eq false
        expect(subject.errors).to eq [
             { user: 'Does not have a valid owner ID to issue a card to' }
           ]
      end

      it 'records errors if the user already has an active card for this account' do
        create(
          :card,
          user: user,
          account: account,
          status: 'active',
          card_product: phy_card_product
        )
        expect(subject.issue_new_card).to eq false
        expect(subject.errors).to eq [
             { user: 'Already has an active card for this account' }
           ]
      end

      it 'records errors if the user already has a suspended card for this account' do
        create(
          :card,
          user: user,
          account: account,
          status: 'suspended',
          card_product: phy_card_product
        )
        expect(subject.issue_new_card).to eq false
        expect(subject.errors).to eq [
             { user: 'Already has an active card for this account' }
           ]
      end

      it 'records errors if the user already has an unactivated card for this account' do
        create(
          :card,
          user: user,
          account: account,
          status: 'unactivated',
          card_product: phy_card_product
        )
        expect(subject.issue_new_card).to eq false
        expect(subject.errors).to eq [
             { user: 'Already has an active card for this account' }
           ]
      end

      it 'records errors if the user already had a card issue record generated in the last few minutes (stop fast retries)' do
        create(
          :card_issue_record,
          user: user,
          account: account,
          idempotency_key: '1234568',
          card_product: phy_card_product
        )
        expect(subject.issue_new_card).to eq false
        expect(subject.errors).to eq [
             {
               user:
                 'Too many cards issued for this user in the last 3 minutes.'
             }
           ]
      end

      it 'issues a new card if the user has no cards' do
        expect { subject.issue_new_card }.to change(CardIssueRecord, :count).by(
          1
        )
        cir = CardIssueRecord.last
        expect(cir.user).to eq user
        expect(cir.account).to eq account
        expect(
          cir.idempotency_key
        ).to eq "card-issuance-#{phy_card_product.id}-abc123-1"
      end

      it 'issues a new card if the users existing card is terminated' do
        old_cir =
          create(
            :card_issue_record,
            user: user,
            account: account,
            idempotency_key: 'old',
            created_at: 10.minutes.ago,
            card_product: phy_card_product
          )
        card = create(:card, user: user, account: account, status: 'terminated')
        expect { subject.issue_new_card }.to change(CardIssueRecord, :count).by(
          1
        )
        expect(subject.errors).to eq []
        cir = CardIssueRecord.last
        expect(cir.user).to eq user
        expect(cir.account).to eq account
        expect(
          cir.idempotency_key
        ).to eq "card-issuance-#{phy_card_product.id}-abc123-2"
      end
    end

    context 'virtual cards' do
      let(:subject) do
        described_class.new(
          account: account,
          user: user,
          card_product: virtual_card_product
        )
      end

      it 'records an error if the user doesnt have an owner id and notifies slack' do
        account.account_ownerships.update_all(tp_owner_id: nil)
        expect(Canary::Escalations::Sre).to receive(:notify).with(
          'Card Issuing Failed - missing owner_id',
          { user_id: user.id, account_id: account.id }
        )
        expect(subject.issue_new_card).to eq false
        expect(subject.errors).to eq [
             { user: 'Does not have a valid owner ID to issue a card to' }
           ]
      end

      it 'issues a new virtual card if the user has no cards' do
        expect { subject.issue_new_card }.to change(CardIssueRecord, :count).by(
          1
        )
        cir = CardIssueRecord.last
        expect(cir.user).to eq user
        expect(cir.account).to eq account
        expect(
          cir.idempotency_key
        ).to eq "card-issuance-#{virtual_card_product.id}-abc123-1"
      end

      it 'issues a new virtual card if the user already has one' do
        create(
          :card,
          account: account,
          user: user,
          card_product: virtual_card_product
        )

        expect { subject.issue_new_card }.to change(CardIssueRecord, :count).by(
          1
        )
        cir = CardIssueRecord.last
        expect(cir.user).to eq user
        expect(cir.account).to eq account
        expect(
          cir.idempotency_key
        ).to eq "card-issuance-#{virtual_card_product.id}-abc123-1"
      end

      it 'issues a new virtual card if the user already has one virtual and one physical' do
        virtual =
          create(
            :card,
            account: account,
            user: user,
            card_product: virtual_card_product
          )
        physical =
          create(
            :card,
            account: account,
            user: user,
            card_product: phy_card_product
          )
        expect(virtual.persisted?).to eq true
        expect(physical.persisted?).to eq true
        expect { subject.issue_new_card }.to change(CardIssueRecord, :count).by(
          1
        )
        cir = CardIssueRecord.last
        expect(cir.user).to eq user
        expect(cir.account).to eq account
        expect(
          cir.idempotency_key
        ).to eq "card-issuance-#{virtual_card_product.id}-abc123-1"
      end
    end
  end
end
