#!/bin/bash

DIR="$( cd "$( dirname "$0"  )" && pwd  )"
cd $DIR


for file in `ls` 
do  
	if [ ! -d $file ];then
		extension=${file#*.}
		if [ $extension = "a" ]; then
			echo $file
			afile=$file"new"
			echo $afile
			lipo $file -thin armv7 -output afile
			ar -x afile      
		fi
	fi
done



touch Header.h
for file in `ls` 
do  
	if [ ! -d $file ];then
		extension=${file#*.}
		if [ $extension = ".onew" ]; then
			echo "#import <ULProtobuf/$file>" >> Header.h
		fi
	fi
done