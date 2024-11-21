require 'rails_helper'

RSpec.describe AccountApplications::Updaters::Tp::Responders::Standard::Approved,
               :include_vault_client do
  let!(:bank) { create(:bank) }
  let(:aa) do
    create(
      :account_application,
      :individual,
      tp_id: 'tp123',
      bank_client: bank.bank_client
    )
  end
  let!(:virtual_card_product) { create(:card_product, modality: 'virtual') }
  let(:pa) { aa.person_applications.last }
  let(:doc_request) { create(:documentation_request, source: pa) }
  let!(:convo) { create(:conversation, source: doc_request, users: [pa.user]) }
  let(:data) { OpenStruct.new(account_id: 'acc_123', status: 'approved') }
  let(:subject) { described_class.new(account_application: aa, data:) }
  let(:account_data) do
    OpenStruct.new(
      id: data.account_id,
      routing_number: '10010010',
      account_number: '001001001',
      status: 'open'
    )
  end

  describe '#process' do
    it 'does nothing if there is no account id in the data' do
      allow(subject).to receive(:upstream_account_data).and_return OpenStruct
        .new
      expect do
        described_class.new(
          account_application: aa,
          data: OpenStruct.new(status: 'approved')
        ).process
      end.to_not change(Account, :count)
      subject.process
    end

    it 'does nothing if an account already exists with that ID' do
      allow(subject).to receive(:upstream_account_data).and_return account_data
      create(:account, tp_id: data.account_id)
      expect { subject.process }.to_not change(Account, :count)
      subject.process
    end

    context 'successful account data' do
      before do
        allow(subject).to receive(
          :upstream_account_data
        ).and_return account_data
      end

      it 'creates an account' do
        expect { subject.process }.to change(Account, :count).by(1)
        expect(subject.account).to have_attributes(
          tp_id: data.account_id,
          mask: 1001,
          tp_funded: nil,
          tp_locked: nil,
          status: 'open',
          bank_client: 'fbo',
          bank:,
          account_type: 'joint'
        )
      end

      it 'links the account to the application' do
        expect(aa.account).to eq nil
        subject.process
        expect(aa.account).to_not eq nil
      end

      it 'archives the documentation request conversation' do
        expect { subject.process }.to(
          change do
            convo.user_conversations.reload.map(&:deleted_at)
          end.from([nil]).to(be_present)
        )
      end

      context 'with a stubbed account' do
        let(:account) { create(:account, tp_id: 'doesnt overlap') }

        before do
          allow(subject.account_application).to receive(
            :create_account
          ).and_return account
        end

        it 'assigns the account team to a household' do
          a = Households::Assigner.new(team: account.team)
          expect(a).to receive(:process)
          expect(Households::Assigner).to receive(:new).with(
            new_household_id: nil,
            team: account.team
          ).and_return a
          subject.process
        end

        it 'assigns account owners' do
          a = Accounts::OwnerAssigner.new(account:, user: pa.user)
          expect(a).to receive(:process)
          expect(Accounts::OwnerAssigner).to receive(:new).with(
            account:,
            user: pa.user
          ).and_return a
          subject.process
        end

        it 'sets up user features' do
          expect(UserFeature).to receive(:set_up_for).with(pa.user)
          subject.process
        end

        it 'runs the team app handler' do
          a = Teams::AccountApplicationHandler.new(aa, account)
          expect(a).to receive(:assign!)
          expect(Teams::AccountApplicationHandler).to receive(:new).with(
            subject.account_application,
            account
          ).and_return a
          subject.process
        end

        it 'issues virtual cards' do
          issuer = Cards::VirtualIssuer.new(user: pa.user, account:)
          expect(issuer).to receive(:process)
            .at_least(account.users.count)
            .times
          expect(Cards::VirtualIssuer).to receive(:new)
            .at_least(account.users.count)
            .times.and_return issuer
          subject.process
        end

        it 'notifies the account owners' do
          onboarding =
            Accounts::OwnerOnboarder.new(account:, user: pa.user)
          expect(onboarding).to receive(:process)
          allow(Accounts::OwnerOnboarder).to receive(:new).and_call_original
          expect(Accounts::OwnerOnboarder).to receive(:new).with(
            account:,
            user: pa.user
          ).and_return onboarding
          expect(
            AccountApplications::ApprovedMailerJob
          ).to receive_message_chain(:set, :perform_later).with(id: account.id)
          subject.process
        end

        it 'finalizes the account application status' do
          expect(Accounts::PostCreateJob).to receive(:perform_later).with(
            id: account.id
          )
          expect(subject.account_application.status).to_not eq 'approved'
          expect(subject.account_application.final_decisioned_at).to eq nil
          subject.process
          expect(subject.account_application.status).to eq 'approved'
          expect(subject.account_application.final_decisioned_at).to_not eq nil
        end
      end
    end
  end
end
