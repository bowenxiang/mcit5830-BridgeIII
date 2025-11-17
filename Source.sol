// SPDX-License-Identifier: MIT
pragma solidity ^0.8.17;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";

contract Source is AccessControl {
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant WARDEN_ROLE = keccak256("BRIDGE_WARDEN_ROLE");
	mapping( address => bool) public approved;
	address[] public tokens;

	event Deposit( address indexed token, address indexed recipient, uint256 amount );
	event Withdrawal( address indexed token, address indexed recipient, uint256 amount );
	event Registration( address indexed token );

    constructor( address admin ) {
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(ADMIN_ROLE, admin);
        _grantRole(WARDEN_ROLE, admin);

    }

	function deposit(address _token, address _recipient, uint256 _amount ) public {
		// 1. Check if the token has been registered
        require(approved[_token], "Source: Token not registered");

        // 2. Transfer tokens from the depositor (msg.sender) to this contract
        //    This uses the approve + transferFrom pattern
        //    User must have approved this contract to spend their tokens first
        ERC20(_token).transferFrom(msg.sender, address(this), _amount);

        // 3. Emit Deposit event so bridge operator knows to mint on destination
        emit Deposit(_token, _recipient, _amount);
	}

	function withdraw(address _token, address _recipient, uint256 _amount ) onlyRole(WARDEN_ROLE) public {
		// 1. Access control is handled by onlyRole(WARDEN_ROLE) modifier
        
        // 2. Transfer tokens from this contract to the recipient
        //    This releases the "real" assets back to the user on source chain
        ERC20(_token).transfer(_recipient, _amount);

        // 3. Emit Withdrawal event
        emit Withdrawal(_token, _recipient, _amount);
	}

	function registerToken(address _token) onlyRole(ADMIN_ROLE) public {
		// 1. Access control is handled by onlyRole(ADMIN_ROLE) modifier

        // 2. Check that the token has not already been registered
        require(!approved[_token], "Source: Token already registered");

        // 3. Add the token to the approved mapping
        approved[_token] = true;

        // 4. Add the token to the tokens array (for tracking/enumeration)
        tokens.push(_token);

        // 5. Emit Registration event
        emit Registration(_token);
	}


}