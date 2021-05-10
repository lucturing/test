module Users
  class NullUser < Object
    attr_reader :id

    def initialize(id)
      @id = id
    end

    def method_missing(meth, *args)
      ::User.new.send(meth, *args)
    end

    def respond_to?(name)
      ::User.new.respond_to? name
    end

    def attributes
      ::User.new.attributes.merge(id: id)
    end
  end
end
