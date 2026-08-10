// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {AggregatorV3Interface} from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";



contract fundme{
    AggregatorV3Interface public pricefeed; // chainlink price feed on sepolia testnet
    uint256 public minimum = 5*1e18;
    address public owner;
    mapping(address => uint256) public addressToAmountFunded; // track how much each person sent
    
        // to send eth
    
    // allow users to send money
    // aloow users to withdraw

    function fund() public payable require(getConversionRate(msg.value) > 1e18); 
    }
    function getPrice () public view returns ( uint256 ) {
    //adress 0x6Df09E975c830ECae5bd4eD9d90f3A95a4f88012
    //Abi
     
    //constructor runs once when contract is deployed

    constructor(address _priceFeedAddress) {
        pricefeed = AggregatorV3Interface(_priceFeedAddress);
        owner = payable(msg.sender); }// person who deploys 
        }

        // modifier , only the owner can run this functions
        modifier onlyOwner() {
        require(msg.sender == owner, "not the owner");
        _;
        }
        // users call this to send eth to the contract
        function fund() public payable {
        /// convert thier eth to USD and check if its enough 
        require(getConversionRate(msg.value) >= minimumUSD, "didnt send enough ETH");
        }

        // track all contribution
        addressToAmountFunded[msg.sender] += msg.value; 
        funders.push(msg.sender); 

        // get the current Eth price in USD (18 decimal format)
        function getPrice();public view returns (uint256) {
            // call chainlink oracle 
            (,int256 price,,,) = priceFeed.latestRoundData();}
            
            // chainlink returns price with 8 decimal, we need 18 
            // so multiply by 1e10(e.g 200000000000 

            //convert an eth amount(in wei) to usd value
            function getConversionRate(uint256 ethAmount) public view returns (uint256) {
                uint256 ethPrice = getPrice(); // eth price in usd (18 decimal)
                uint256 ethAmountInUsd = (ethPrice * ethAmount) / 1e18; // eth amount in usd
                return ethAmountInUsd; // return the usd amount
                }

                // owner can withdraw all funds 
                function withdraw() public onlyOwner {
                    // send all balance to the owner 
                    payable(owner).transfer(address(this).balance);}

                // reset everyones funding amount (optional but a good practice)
                for (uint256 i = 0; i < funders.length; i++) {
                    address funder = funders[i];
                    addressToAmountFunded[funder] = 0; 
                      funders = new address[](0);}// reset the array 

                // fallback: if someone sends Eth without calling funds()
                fallback() external payable {
                    fund();
               }

}