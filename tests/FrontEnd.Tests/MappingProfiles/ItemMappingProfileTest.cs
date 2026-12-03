using BillerContracts.Responses.Item;
using FrontEnd.MappingProfiles;

namespace FrontEnd.Tests.MappingProfiles;

public class ItemMappingProfileTest
{
    [Fact]
    public void ToUpdateRequest_GivenResponse_MapsAllProperties()
    {
        //Arrange
        var from = new ItemResponse
        {
            Id = Guid.NewGuid(),
            SellerId = Guid.NewGuid(),
            Name = "Iron throne",
            Price = 123.67M,
            Quantity = 66,
            CustomersOnly = true,
            Customers = [new ItemCustomerResponse { CustomerId = Guid.NewGuid(), Price = 45M }]
        };

        //Act
        var to = from.ToUpdateRequest();

        //Assert
        MappingTestHelper.TestMappedAllTo(from, to);
    }
}
