require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::EditCxComplaint do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let!(:primary_user) { account.users.first }
  let(:secondary_user) { account.users.last }
  let!(:txes) { create_list(:tran, 3, account:) }
  let!(:convo) { create(:conversation) }
  let!(:user_conversation) do
    convo.user_conversations.create(user: primary_user)
  end

  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, context:, field: nil)
  end

  let!(:params) do
    OpenStruct.new(
      user_ids: [primary_user.id, secondary_user.id],
      conversation_id: convo.id,
      date_of_complaint: '2021-06-01',
      description: 'description',
      resolution: 'resolution',
      tag: 'tag',
      sub_tag: 'sub_tag',
      status: 'status',
      cx_lead: 'Sam',
      raised_to_compliance: false,
      reported_to_regulatory_authority: false,
      escalate_to_piermont: false,
      date_of_resolution: '2021-06-01',
      received_by: 'Godzilla'
    )
  end

  let!(:complaint) do
    create(
      :cx_complaint,
      creator: admin,
      conversation_id: params.conversation_id,
      date_of_complaint: params.date_of_complaint,
      description: params.description,
      resolution: params.resolution,
      tag: params.tag,
      sub_tag: params.sub_tag,
      status: params.status,
      cx_lead: params.cx_lead
    )
  end

  describe '#resolve' do
    it 'requires a complaint id' do
      expect { subject.resolve }.to raise_error ArgumentError
      expect { subject.resolve(id: complaint.id) }.to_not raise_error
    end

    context 'without an authenticated admin' do
      let(:context) { { current_admin: nil } }
      it 'returns an error' do
        expect(subject.resolve(id: complaint.id)).to eq OpenStruct.new(
          cx_complaint: nil,
          errors: [path: %w[attributes admin], message: 'must be signed in']
        )
      end
    end

    context 'with an authenticated admin' do
      args = %w[
        description
        resolution
        status
        tag
        sub_tag
        cx_lead
        raised_to_compliance
        received_by
        date_of_resolution
        reported_to_regulatory_authority
        escalate_to_piermont
      ]

      args.map do |arg|
        it "updates the #{arg} if present" do
          expect(complaint[:arg]).to eq params[:arg]
          r = subject.resolve(id: complaint.id, "#{arg}": 'bologna')
          expect(r.errors).to eq []
          complaint.reload
          expect(r.cx_complaint[:arg]).to eq complaint[:arg]
        end
      end

      it 'updates raised to compliance if present' do
        expect(complaint.raised_to_compliance).to eq false
        r = subject.resolve(id: complaint.id, raised_to_compliance: true)
        expect(r.errors).to eq []
        expect(r.cx_complaint.raised_to_compliance).to eq complaint.reload
                                                                   .raised_to_compliance
      end

      it 'updates the description, resolution and raised to compliance flag if provided' do
        updated_complaint_obj =
          subject.resolve(
            id: complaint.id,
            description: 'hehe',
            resolution: 'join a gym',
            raised_to_compliance: true
          )
        expect(updated_complaint_obj.errors).to eq []
        updated_complaint = updated_complaint_obj.cx_complaint
        expect(updated_complaint.description).to eq complaint.reload.description
        expect(updated_complaint.resolution).to eq complaint.reload.resolution
        expect(updated_complaint.raised_to_compliance).to eq complaint.reload
                                                                      .raised_to_compliance
      end

      context 'with various related transaction ids' do
        let(:update_params) do
          {
            id: complaint.id,
            transaction_ids: [txes.first.id],
            undisputed_transaction_ids: [txes.last.id],
            paid_out_by_zeta_transaction_ids: [txes.second.id]
          }
        end

        it 'updates the complaint w/the right txes' do
          complaint.update!(
            cx_complaint_trans_attributes: [
              relation_type: 'submitted_for_chargeback',
              tran_id: txes.first.id
            ]
          )
          expect { subject.resolve(**update_params) }.to change {
                                                           [
                                                             complaint.reload.tran_ids,
                                                             complaint.reload.undisputed_tran_ids,
                                                             complaint.reload.paid_out_by_zeta_tran_ids
                                                           ]
                                                         }
            .from([[txes.first.id], [], []])
            .to([[txes.first.id], [txes.last.id], [txes.second.id]])
        end
      end

      context 'with various related transaction data' do
        let(:update_params) do
          {
            id: complaint.id,
            disputed_transactions: [{ tran_id: txes.first.id }],
            undisputed_transactions: [
              { tran_id: txes.last.id, dispute_id: 'dispute123' }
            ],
            paid_out_by_zeta_transactions: [
              { tran_id: txes.second.id, dispute_id: 'dispute456' }
            ]
          }
        end

        it 'updates the complaint w/the right txes' do
          complaint.update!(
            cx_complaint_trans_attributes: [
              relation_type: 'submitted_for_chargeback',
              tran_id: txes.first.id
            ]
          )
          expect { subject.resolve(**update_params) }.to(
            change do
              [
                complaint.reload.disputed_cx_complaint_trans,
                complaint.reload.undisputed_cx_complaint_trans,
                complaint.reload.paid_out_by_zeta_cx_complaint_trans
              ]
            end.from(
              [
                a_collection_containing_exactly(
                  an_object_having_attributes(
                    tran_id: txes.first.id,
                    dispute_id: nil
                  )
                ),
                [],
                []
              ]
            ).to(
              [
                a_collection_containing_exactly(
                  an_object_having_attributes(
                    tran_id: txes.first.id,
                    dispute_id: nil
                  )
                ),
                a_collection_containing_exactly(
                  an_object_having_attributes(
                    tran_id: txes.last.id,
                    dispute_id: 'dispute123'
                  )
                ),
                a_collection_containing_exactly(
                  an_object_having_attributes(
                    tran_id: txes.second.id,
                    dispute_id: 'dispute456'
                  )
                )
              ]
            )
          )
        end
      end

      it 'returns an error if the complaint cannot be found' do
        expect(subject.resolve(id: 9_383_489)).to eq OpenStruct.new(
          cx_complaint: nil,
          errors: [
            path: %w[attributes complaint],
            message: 'could not be found'
          ]
        )
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation adminEditCxComplaint($input: EditCxComplaintInput!) {
          adminEditCxComplaint(input: $input) {
            cxComplaint {
              id
              description
              resolution
              disputedCxComplaintTrans {
                tranId
                disputeId
              }
            }
            errors {
              path
              message
            }
          }
        }
    GRAPHQL

    context 'editCxComplaint type' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: {
              id: complaint.id,
              description: 'a whole new world',
              resolution: 'a new fantastic point of view',
              disputed_transactions: [{
                tranId: txes.first.id,
                disputeId: 'dispute123'
              }]
            }
          },
          context: {
            current_admin: admin
          }
        )
      end

      it 'should return the expected response' do
        expect(response.data).to match(
          'adminEditCxComplaint' => {
            'cxComplaint' => {
              'id' => complaint.id.to_s,
              'description' => 'a whole new world',
              'resolution' => 'a new fantastic point of view',
              'disputedCxComplaintTrans' => [{
                'tranId' => txes.first.id.to_s,
                'disputeId' => 'dispute123'
              }]
            },
            'errors' => []
          }
        )
      end
    end
  end
end
