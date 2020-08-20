module Types
  class KpiRecordType < BaseObject
    description 'Keys for clients'

    field :id, ID, null: true, description: 'The record id'
    field :data,
          String,
          null: true,
          description: 'The data for the record as a JSON encoded string'
    def data
      @object.data.to_json.to_s
    end

    field :range_type, String, null: true, description: 'The type of the range'

    field :range_start,
          String,
          null: true, description: 'The start date of the record range'
    def range_start
      @object.range_start.iso8601
    end

    field :range_end,
          String,
          null: true, description: 'The end date of the record range'
    def range_end
      @object.range_end.iso8601
    end

    field :scope,
          String,
          null: true, description: 'The scope of the data, e.g. cohort'

    field :updated_at,
          String,
          null: true, description: 'The last update timestamp of the data'
    def updated_at
      @object.updated_at&.iso8601
    end

    field :last_sibling,
          Types::KpiRecordType,
          null: true,
          description:
            'The KPI record right before this one based on range type'
    def last_sibling
      return nil unless @object.last_sibling
      @object.presenter.new(record: @object.last_sibling).present
    end
  end
end
