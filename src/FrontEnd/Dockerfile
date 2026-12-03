#See https://aka.ms/customizecontainer to learn how to customize your debug container and how Visual Studio uses this Dockerfile to build your images for faster debugging.
# BILLER_LOCAL_CONTRACTS=true builds against a BillerContracts checkout given as the build context
# "contracts" (docker-compose.local-contracts.yml, make run-local) instead of the NuGet package.

FROM mcr.microsoft.com/dotnet/aspnet:10.0 AS base
USER app
WORKDIR /app
EXPOSE 8080
EXPOSE 8081

# Empty unless the build context "contracts" replaces it
FROM scratch AS contracts

FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
ARG BUILD_CONFIGURATION=Release
ARG BILLER_LOCAL_CONTRACTS=false
WORKDIR /src
COPY --from=contracts / /BillerContracts/
RUN rm -rf /BillerContracts/*/bin /BillerContracts/*/obj
COPY ["src/FrontEnd/FrontEnd.csproj", "src/FrontEnd/"]
COPY ["src/Domain/Domain.csproj", "src/Domain/"]
RUN dotnet restore "./src/FrontEnd/./FrontEnd.csproj" -p:BillerLocalContracts=$BILLER_LOCAL_CONTRACTS
COPY . .
WORKDIR "/src/src/FrontEnd"
RUN dotnet build "./FrontEnd.csproj" -c $BUILD_CONFIGURATION -o /app/build -p:BillerLocalContracts=$BILLER_LOCAL_CONTRACTS

FROM build AS publish
ARG BUILD_CONFIGURATION=Release
ARG BILLER_LOCAL_CONTRACTS=false
RUN dotnet publish "./FrontEnd.csproj" -c $BUILD_CONFIGURATION -o /app/publish /p:UseAppHost=false -p:BillerLocalContracts=$BILLER_LOCAL_CONTRACTS

FROM base AS final
WORKDIR /app
COPY --from=publish /app/publish .
ENTRYPOINT ["dotnet", "FrontEnd.dll"]