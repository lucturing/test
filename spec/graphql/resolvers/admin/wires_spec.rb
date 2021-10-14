require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::Wires do
  let(:admin) { create(:admin) }
  let(:account) { create(:account, bank_client: 'fbo') }
  let(:user) { account.users.first }

  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let!(:wire) do
    create :transfer,
           :wire,
           provider: 'wire',
           status: 'pending',
           creator: account.users.first,
           account: account,
           amount_in_cents: 999_900
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an empty response' do
        ctx.update(current_admin: nil)
        expect(subject.resolve).to eq OpenStruct.new(
             transfers: ::Transfer.none,
             page_count: 1
           )
      end
    end

    context 'with an authenticated admin' do
      it 'returns all the wires' do
        expect(subject.resolve).to eq OpenStruct.new(
             transfers: [wire],
             page_count: 1
           )
      end

      context 'with a valid filter' do
        let!(:wire_dos) do
          create :transfer,
                 provider: 'wire',
                 status: 'sent',
                 creator: account.users.first,
                 account: account,
                 amount_in_cents: 999_900
        end
        it 'returns wires based on filter criteria sent' do
          expect(subject.resolve(filter: 'sent')).to eq OpenStruct.new(
               transfers: [wire_dos],
               page_count: 1
             )
        end

        it 'returns wires based on filter criteria canceled' do
          wire.update(status: 'canceled')
          expect(subject.resolve(filter: 'canceled')).to eq OpenStruct.new(
               transfers: [wire],
               page_count: 1
             )
        end

        it 'returns wires based on filter criteria pending' do
          wire.update(status: 'pending')
          wire_dos.update(status: 'pending')
          expect(
            subject.resolve(filter: 'pending').transfers
          ).to contain_exactly(wire, wire_dos)
        end
      end
    end
  end
end
