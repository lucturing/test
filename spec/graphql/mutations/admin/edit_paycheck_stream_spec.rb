require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::EditPaycheckStream do
  let(:admin) { create(:admin) }

  let(:paycheck_stream) do
    create(:paycheck_stream)
  end

  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { { current_admin: nil } }

      it 'returns an error response' do
        ctx.update(current_admin: nil)
        expect(
          subject.resolve(paycheck_stream_id: paycheck_stream.id)
        ).to eq OpenStruct.new(
          ok: false,
          paycheck_stream: nil,
          errors: [path: %w[attributes admin], message: 'must be signed in']
        )
      end
    end

    context 'with an authenticated admin' do
      context 'archiving' do
        it 'sets the archived_at time stamp' do
          expect do
            subject.resolve(
              paycheck_stream_id: paycheck_stream.id,
              archived: true
            )
          end.to(change do
                   paycheck_stream.reload.archived_at
                 end.from(nil).to(be_present))
        end
      end

      context 'with an arg status of activate' do
        it 'removes the deactivated at timestamp' do
          paycheck_stream.update(archived_at: 1.hours.ago)
          r = subject.resolve(
            paycheck_stream_id: paycheck_stream.id,
            archived: false
          )
          expect(r.paycheck_stream.archived_at).to eq nil
        end

        it 'wont update the timestamp if its already active' do
          expect(paycheck_stream.archived_at).to eq nil
          expect(
            subject.resolve(
              paycheck_stream_id: paycheck_stream.id,
              archived: false
            )
          ).to eq OpenStruct.new(paycheck_stream:, ok: true, errors: [])
        end
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation adminEditPaycheckStream($input: AdminEditPaycheckStreamInput!) {
          adminEditPaycheckStream(input: $input) {
            ok
            paycheckStream {
              id
              archivedAt
            }
            errors {
              path
              message
            }
          }
        }
    GRAPHQL

    let(:response) do
      mutation(
        query_string,
        variables: {
          input: {
            paycheck_stream_id: paycheck_stream.id,
            archived: true
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      puts response.errors if response.errors.present?
      r = response.data['adminEditPaycheckStream']
      expect(r).to match(
        'ok' => true,
        'paycheckStream' => {
          'id' => paycheck_stream.id.to_s,
          'archivedAt' => paycheck_stream.reload.archived_at.iso8601
        },
        'errors' => []
      )
    end
  end
end
