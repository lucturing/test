require 'rails_helper'

RSpec.describe Users::OwnerSync do
  let!(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:tp_id) { 'pp_1' }
  let!(:pa) { user.person_applications.create(external_id: tp_id) }
  let!(:account_app) do
    account.create_account_application(
      person_application_ids: [pa.id],
      user_ids: [user.id],
      product: 'personal_checking'
    )
  end
  let(:subject) { described_class.new(account: account, user: user) }

  describe '#new' do
    it 'requires an account and user' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#account_owner_ids' do
    it 'gets the person_ids array from the account' do
      expect(account.vault_client).to receive_message_chain(
        :account_api,
        :get
      ).and_return OpenStruct.new(
                                                            data:
                                                              OpenStruct.new(
                                                                person_ids: %w[
                                                                  abc123
                                                                  abc234
                                                                ]
                                                              )
                                                          )
      expect(subject.account_owner_ids).to eq %w[abc123 abc234]
    end
  end

  describe '#reenqueue' do
    it 'enqueues the job' do
      expect(Users::OwnerSyncJob).to receive_message_chain(:set, :perform_later)
        .with(account_id: account.id, user_id: user.id)
      subject.reenqueue
    end
  end

  describe '#process' do
    it 'doesnt do anything if the user already has an id' do
      user.account_ownerships.find_by(account: account).update(
        tp_owner_id: 'abc123'
      )
      expect(account.vault_client).to_not receive(:person_application_api)
      expect(subject.process).to eq true
    end

    it 'returns false if it cant fetch owner ids' do
      expect(subject).to receive(:account_owner_ids).and_return []
      expect(account.vault_client).to_not receive(:person_application_api)
      expect(subject.process).to eq false
    end

    context 'with present owner ids' do
      before do
        allow(subject).to receive(:account_owner_ids).and_return %w[abc123]
        expect(user.owner_id_for_account(account)).to eq nil
      end

      it 'stores the id of the person from the person app if available' do
        expect(account.vault_client).to receive_message_chain(
          :person_application_api,
          :get
        ).with(id: tp_id).and_return OpenStruct.new(
                                                                                        data:
                                                                                          OpenStruct
                                                                                            .new(
                                                                                            person_id:
                                                                                              'abc123'
                                                                                          )
                                                                                      )
        subject.process
        expect(user.reload.owner_id_for_account(account)).to eq 'abc123'
      end

      context 'with no matching person application' do
        before do
          allow(account.vault_client).to receive_message_chain(
            :person_application_api,
            :get
          ).with(id: tp_id).and_return OpenStruct.new(
                                                                                          data:
                                                                                            OpenStruct
                                                                                              .new(
                                                                                              person_id:
                                                                                                ''
                                                                                            )
                                                                                        )
        end

        it 'gets the matching person from the person id queries based on email' do
          expect(account.vault_client).to receive_message_chain(
            :person_api,
            :get
          ).with(id: 'abc123').and_return OpenStruct.new(
                                                                                 data:
                                                                                   OpenStruct
                                                                                     .new(
                                                                                     id:
                                                                                       'abc123',
                                                                                     email:
                                                                                       user
                                                                                         .email
                                                                                   )
                                                                               )
          subject.process
          expect(user.reload.owner_id_for_account(account)).to eq 'abc123'
        end

        it 'gets the matching person if the phone number matches' do
          user.pfm_user.update(phone_number: '1231231234')
          expect(account.vault_client).to receive_message_chain(
            :person_api,
            :get
          ).with(id: 'abc123').and_return OpenStruct.new(
                                                                                 data:
                                                                                   OpenStruct
                                                                                     .new(
                                                                                     id:
                                                                                       'abc123',
                                                                                     email:
                                                                                       'no-match',
                                                                                     phone_number:
                                                                                       user
                                                                                         .phone_number
                                                                                   )
                                                                               )
          subject.process
          expect(user.reload.owner_id_for_account(account)).to eq 'abc123'
        end

        it 'gets the matching person if the ssn last4 matches' do
          user.profile.update(ssn_last_4: '1234')
          expect(account.vault_client).to receive_message_chain(
            :person_api,
            :get
          ).with(id: 'abc123').and_return OpenStruct.new(
                                                                                 data:
                                                                                   OpenStruct
                                                                                     .new(
                                                                                     id:
                                                                                       'abc123',
                                                                                     tin_last4:
                                                                                       '1234'
                                                                                   )
                                                                               )
          subject.process
          expect(user.reload.owner_id_for_account(account)).to eq 'abc123'
        end

        it 'reenqueues the job if treasury doesnt give us person data back' do
          expect(account.vault_client).to receive_message_chain(
            :person_api,
            :get
          ).with(id: 'abc123').and_return nil
          expect(subject).to receive(:reenqueue)
          subject.process
        end

        context 'with missing TP data' do
          before do
            expect(account.vault_client).to receive_message_chain(
              :person_api,
              :get
            ).with(id: 'abc123').and_return OpenStruct.new(
                                                                                   data:
                                                                                     OpenStruct
                                                                                       .new(
                                                                                       id:
                                                                                         'abc123'
                                                                                     )
                                                                                 )
          end

          it 'captures an error' do
            expect(Raven).to receive(:capture_message).with(
              "User ##{
                user.id
              } could not auto-match for external_id. Please assist."
            )
            subject.process
          end
        end
      end
    end
  end
end
